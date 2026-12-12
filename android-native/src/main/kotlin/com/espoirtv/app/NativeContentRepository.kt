package com.espoirtv.app

import android.content.Context
import android.util.Xml
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import org.xmlpull.v1.XmlPullParser
import java.net.HttpURLConnection
import java.net.URL
import java.util.zip.GZIPInputStream

data class TvItem(
    val name: String,
    val category: String,
    val streamUrl: String,
    val logoUrl: String? = null,
    val tvgId: String? = null,
    val nowPlaying: String? = null,
    val nextPlaying: String? = null,
    val headers: Map<String, String> = emptyMap()
)

object NativeContentRepository {
    private const val REMOTE_CONFIG = "https://raw.githubusercontent.com/Jozeepiano/ESPOIR-TV/main/abby-tv-config.json"
    private const val AFRICA_M3U = "https://iptv-org.github.io/iptv/regions/afr.m3u"
    private const val LG_US_M3U = "https://raw.githubusercontent.com/BuddyChewChew/lg-playlist-generator/refs/heads/main/lg_channels_us.m3u"
    private const val DEFAULT_EPG = "https://epg.kanya.io/us/guide.xml.gz"

    private fun get(url: String): ByteArray {
        val connection = URL(url).openConnection() as HttpURLConnection
        connection.connectTimeout = 15000
        connection.readTimeout = 35000
        connection.setRequestProperty("User-Agent", "ESPOIR-TV/1.0 AndroidTV")
        connection.setRequestProperty("Accept", "*/*")
        return try {
            if (connection.responseCode !in 200..299) byteArrayOf()
            else connection.inputStream.use { it.readBytes() }
        } finally { connection.disconnect() }
    }

    private fun parseM3u(text: String, defaultCategory: String): List<TvItem> {
        val rows = mutableListOf<TvItem>()
        var title: String? = null
        var category = defaultCategory
        var logo: String? = null
        var tvgId: String? = null
        var headers = emptyMap<String, String>()
        for (line0 in text.lineSequence()) {
            val line = line0.trim()
            if (line.startsWith("#EXTINF", true)) {
                title = line.substringAfterLast(',').trim().ifBlank { "Unknown channel" }
                category = Regex("""group-title="([^"]*)"""", RegexOption.IGNORE_CASE).find(line)?.groupValues?.get(1) ?: defaultCategory
                logo = Regex("""tvg-logo="([^"]*)"""", RegexOption.IGNORE_CASE).find(line)?.groupValues?.get(1)
                tvgId = Regex("""tvg-id="([^"]*)"""", RegexOption.IGNORE_CASE).find(line)?.groupValues?.get(1)
                headers = emptyMap()
            } else if (line.startsWith("#EXTVLCOPT:http-user-agent=", true)) {
                headers = headers + ("User-Agent" to line.substringAfter("="))
            } else if (line.startsWith("#EXTHTTP:", true)) {
                val json = runCatching { JSONObject(line.substringAfter(":")) }.getOrNull()
                if (json != null) {
                    val map = mutableMapOf<String, String>()
                    json.keys().forEach { key -> map[key] = json.optString(key) }
                    headers = headers + map
                }
            } else if (line.isNotEmpty() && !line.startsWith("#") && title != null) {
                if (line.startsWith("http://") || line.startsWith("https://")) {
                    rows += TvItem(title!!, category, line, logo, tvgId, headers = headers)
                }
                title = null; logo = null; tvgId = null; headers = emptyMap()
            }
        }
        return rows
    }

    suspend fun load(context: Context, route: String): List<TvItem> = withContext(Dispatchers.IO) {
        val configText = runCatching { String(get(REMOTE_CONFIG)) }.getOrDefault("{}")
        val config = runCatching { JSONObject(configText) }.getOrDefault(JSONObject())
        val urls = when (route) {
            "live" -> listOf(AFRICA_M3U, LG_US_M3U)
            "sports" -> listOf("asset://sports.m3u")
            "movies" -> {
                val movieConfig = config.optJSONObject("movies")
                if (movieConfig?.optBoolean("enabled", true) == false) emptyList()
                else {
                    val array = movieConfig?.optJSONArray("playlists")
                    (0 until (array?.length() ?: 0)).mapNotNull { i ->
                        val item = array?.optJSONObject(i) ?: return@mapNotNull null
                        if (!item.optBoolean("enabled", true)) null else item.optString("url").takeIf { it.startsWith("http") }
                    }
                }
            }
            else -> emptyList()
        }
        val combined = mutableListOf<TvItem>()
        val seen = mutableSetOf<String>()
        for (url in urls) {
            val bytes = runCatching {
                if (url.startsWith("asset://")) context.assets.open(url.removePrefix("asset://")).use { it.readBytes() }
                else get(url)
            }.getOrDefault(byteArrayOf())
            if (bytes.isEmpty()) continue
            val parsed = parseM3u(String(bytes), route)
            parsed.forEach { if (seen.add(it.streamUrl)) combined += it }
        }
        if (route == "sports" && combined.isNotEmpty()) {
            val epgUrl = config.optString("sportsEpgUrl", DEFAULT_EPG).ifBlank { DEFAULT_EPG }
            val epg = runCatching { loadEpg(epgUrl) }.getOrDefault(emptyMap())
            val now = System.currentTimeMillis()
            return@withContext combined.map { item ->
                val shows = item.tvgId?.let { epg[it] }.orEmpty()
                val current = shows.firstOrNull { now >= it.first && now < it.second }
                val next = shows.firstOrNull { it.first > now }
                item.copy(nowPlaying = current?.third, nextPlaying = next?.third)
            }
        }
        combined
    }

    private fun loadEpg(url: String): Map<String, List<Triple<Long, Long, String>>> {
        val bytes = get(url)
        if (bytes.isEmpty()) return emptyMap()
        val xml = if (url.substringBefore("?").endsWith(".gz")) GZIPInputStream(bytes.inputStream()).bufferedReader().use { it.readText() } else String(bytes)
        val parser = Xml.newPullParser()
        parser.setInput(xml.reader())
        val result = mutableMapOf<String, MutableList<Triple<Long, Long, String>>>()
        var channel = ""
        var start = 0L
        var stop = 0L
        var title = ""
        var event = parser.eventType
        while (event != XmlPullParser.END_DOCUMENT) {
            when (event) {
                XmlPullParser.START_TAG -> when (parser.name) {
                    "programme" -> {
                        channel = parser.getAttributeValue(null, "channel") ?: ""
                        start = parseXmlTime(parser.getAttributeValue(null, "start"))
                        stop = parseXmlTime(parser.getAttributeValue(null, "stop"))
                        title = ""
                    }
                    "title" -> title = parser.nextText()
                }
                XmlPullParser.END_TAG -> if (parser.name == "programme" && channel.isNotBlank() && title.isNotBlank()) {
                    result.getOrPut(channel) { mutableListOf() }.add(Triple(start, stop, title))
                }
            }
            event = parser.next()
        }
        return result
    }

    private fun parseXmlTime(value: String?): Long {
        if (value.isNullOrBlank()) return 0L
        return runCatching {
            val raw = value.trim()
            val fmt = java.text.SimpleDateFormat("yyyyMMddHHmmss Z", java.util.Locale.US)
            fmt.parse(raw)?.time ?: 0L
        }.getOrDefault(0L)
    }
}
