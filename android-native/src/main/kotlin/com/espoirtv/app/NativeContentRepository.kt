package com.espoirtv.app

import android.content.Context
import android.util.Xml
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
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
    val headers: Map<String, String> = emptyMap(),
    val id: String = ChannelClassifier.stableId(tvgId, streamUrl)
)

object NativeContentRepository {
    private const val REMOTE_CONFIG = "https://raw.githubusercontent.com/Jozeepiano/ESPOIR-TV/main/espoir-tv-config.json"
    private const val FALLBACK_PLAYLIST = "https://raw.githubusercontent.com/Jozeepiano/ESPOIR-TV/fbbdc02908a449c9cbb8acc28927efb55f5b2f50/remote/index-clean.m3u"
    private const val DEFAULT_EPG = "https://epg.kanya.io/us/guide.xml.gz"
    private const val CACHE_NAME = "espoir_channel_catalogue"
    private const val CACHE_KEY = "all_channels_json"
    private const val CACHE_TIME = "all_channels_cached_at"
    private const val CACHE_TTL_MS = 6 * 60 * 60 * 1000L

    private fun get(url: String, connectTimeoutMs: Int = 30000, readTimeoutMs: Int = 90000): ByteArray {
        val connection = URL(url).openConnection() as HttpURLConnection
        connection.connectTimeout = connectTimeoutMs
        connection.readTimeout = readTimeoutMs
        connection.instanceFollowRedirects = true
        connection.setRequestProperty("User-Agent", "ESPOIR-TV/1.0 AndroidTV")
        connection.setRequestProperty("Accept", "*/*")
        connection.setRequestProperty("Accept-Encoding", "identity")
        return try {
            if (connection.responseCode !in 200..299) {
                android.util.Log.e("EspoirPlaylist", "HTTP ${connection.responseCode} while loading $url")
                byteArrayOf()
            }
            else connection.inputStream.use { it.readBytes() }
        } finally { connection.disconnect() }
    }

    internal fun parseM3u(
        text: String,
        keywords: Map<ChannelCategory, List<String>> = ChannelClassifier.defaultKeywords
    ): List<TvItem> {
        val rows = mutableListOf<TvItem>()
        var title: String? = null
        var groupTitle: String? = null
        var logo: String? = null
        var tvgId: String? = null
        var headers = emptyMap<String, String>()
        for (line0 in text.lineSequence()) {
            val line = line0.trim()
            if (line.startsWith("#EXTINF", true)) {
                title = line.substringAfterLast(',').trim().ifBlank { "Unknown channel" }
                groupTitle = Regex("""group-title="([^"]*)"""", RegexOption.IGNORE_CASE).find(line)?.groupValues?.get(1)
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
                    val category = ChannelClassifier.classify(groupTitle, title!!, keywords)
                    rows += TvItem(title!!, category.key, line, logo, tvgId, headers = headers)
                }
                title = null
                groupTitle = null
                logo = null
                tvgId = null
                headers = emptyMap()
            }
        }
        return rows
    }

    suspend fun load(context: Context, route: String): List<TvItem> = withContext(Dispatchers.IO) {
        val all = loadAll(context)
        val category = when (route) {
            "movies" -> ChannelCategory.MOVIES
            "series" -> ChannelCategory.SERIES
            "sports" -> ChannelCategory.SPORTS
            "kids" -> ChannelCategory.KIDS
            "music" -> ChannelCategory.MUSIC
            else -> null
        }
        val selected = if (route == "live" || category == null) all else ChannelClassifier.filter(all, category)
        if (route == "sports" && selected.isNotEmpty()) {
            val config = readRemoteConfig()
            val epgUrl = config.optString("sportsEpgUrl", DEFAULT_EPG).ifBlank { DEFAULT_EPG }
            val epg = runCatching { loadEpg(epgUrl) }.getOrDefault(emptyMap())
            val now = System.currentTimeMillis()
            return@withContext selected.map { item ->
                val shows = item.tvgId?.let { epg[it] }.orEmpty()
                val current = shows.firstOrNull { now >= it.first && now < it.second }
                val next = shows.firstOrNull { it.first > now }
                item.copy(nowPlaying = current?.third, nextPlaying = next?.third)
            }
        }
        selected
    }

    suspend fun getRecommended(context: Context): List<TvItem> = withContext(Dispatchers.IO) {
        val all = loadAll(context).distinctBy { it.id }
        val priority = listOf("series", "movies", "sports", "kids", "music", "live")
        val buckets = priority.associateWith { key ->
            when (key) {
                "live" -> all.filter { it.category !in setOf("movies", "series", "sports", "kids", "music") }
                else -> all.filter { it.category == key }
            }.sortedBy { it.name.lowercase() }
        }
        val result = mutableListOf<TvItem>()
        var index = 0
        while (result.size < 12 && buckets.values.any { index < it.size }) {
            priority.forEach { key -> buckets[key]?.getOrNull(index)?.let { item -> if (result.none { it.id == item.id }) result += item } }
            index++
        }
        result
    }

    private suspend fun loadAll(context: Context): List<TvItem> {
        val prefs = context.getSharedPreferences(CACHE_NAME, Context.MODE_PRIVATE)
        val cached = prefs.getString(CACHE_KEY, null)
        val cachedAt = prefs.getLong(CACHE_TIME, 0L)
        if (!cached.isNullOrBlank() && System.currentTimeMillis() - cachedAt < CACHE_TTL_MS) {
            decodeItems(cached).takeIf { it.isNotEmpty() }?.let { return it }
        }

        val config = readRemoteConfig()
        val urls = linkedSetOf<String>()
        val channelPlaylists = config.optJSONArray("channelPlaylists")
        for (i in 0 until (channelPlaylists?.length() ?: 0)) {
            val entry = channelPlaylists?.optJSONObject(i) ?: continue
            if (!entry.optBoolean("enabled", true)) continue
            entry.optString("url").takeIf { it.startsWith("http://") || it.startsWith("https://") }?.let(urls::add)
        }
        val moviePlaylists = config.optJSONObject("movies")?.optJSONArray("playlists")
        for (i in 0 until (moviePlaylists?.length() ?: 0)) {
            val entry = moviePlaylists?.optJSONObject(i) ?: continue
            if (!entry.optBoolean("enabled", true)) continue
            entry.optString("url").takeIf { it.startsWith("http://") || it.startsWith("https://") }?.let(urls::add)
        }

        // Always retain a known-good catalogue fallback. Remote config may be temporarily unreachable on mobile networks.
        urls.add(FALLBACK_PLAYLIST)
        android.util.Log.i("EspoirPlaylist", "Configured ${urls.size} playlist URL(s); starting catalogue load")
        val keywords = ChannelClassifier.fromConfig(config)
        val combined = linkedMapOf<String, TvItem>()
        val seenStreamUrls = mutableSetOf<String>()
        for (url in urls) {
            val bytes = runCatching { get(url) }.onFailure { android.util.Log.e("EspoirPlaylist", "Failed to download $url", it) }.getOrDefault(byteArrayOf())
            if (bytes.isEmpty()) continue
            val parsed = runCatching { parseM3u(String(bytes, Charsets.UTF_8), keywords) }
                .onFailure { android.util.Log.e("EspoirPlaylist", "Failed to parse $url", it) }
                .getOrDefault(emptyList())
            android.util.Log.i("EspoirPlaylist", "Loaded ${parsed.size} channels from $url")
            parsed.forEach { item ->
                if (item.id !in combined && item.streamUrl !in seenStreamUrls) {
                    combined[item.id] = item
                    seenStreamUrls += item.streamUrl
                }
            }
        }
        // Include the user's curated 1,119-entry sports playlist in the native TV catalogue.
        val bundledSports = runCatching {
            context.assets.open("sports.m3u").bufferedReader(Charsets.UTF_8).use { reader ->
                parseM3u(reader.readText(), keywords)
            }
        }.onFailure { android.util.Log.e("EspoirPlaylist", "Failed to read bundled sports playlist", it) }
            .getOrDefault(emptyList())
        bundledSports.forEach { item ->
            if (item.id !in combined && item.streamUrl !in seenStreamUrls) {
                combined[item.id] = item
                seenStreamUrls += item.streamUrl
            }
        }
        android.util.Log.i("EspoirPlaylist", "Added ${bundledSports.size} bundled sports channels")

        val fresh = combined.values.toList()
        if (fresh.isNotEmpty()) {
            prefs.edit().putString(CACHE_KEY, encodeItems(fresh)).putLong(CACHE_TIME, System.currentTimeMillis()).apply()
            return fresh
        }
        return cached?.let(::decodeItems).orEmpty()
    }

    private fun readRemoteConfig(): JSONObject {
        val text = runCatching { String(get(REMOTE_CONFIG, 10000, 15000), Charsets.UTF_8) }
            .onFailure { android.util.Log.e("EspoirPlaylist", "Remote config unavailable; using fallback playlist", it) }
            .getOrDefault("{}")
        return runCatching { JSONObject(text) }
            .onFailure { android.util.Log.e("EspoirPlaylist", "Remote config JSON is invalid", it) }
            .getOrDefault(JSONObject())
    }

    private fun encodeItems(items: List<TvItem>): String = JSONArray().apply {
        items.forEach { item ->
            put(JSONObject().apply {
                put("name", item.name); put("category", item.category); put("streamUrl", item.streamUrl)
                put("logoUrl", item.logoUrl ?: JSONObject.NULL); put("tvgId", item.tvgId ?: JSONObject.NULL)
                put("headers", JSONObject(item.headers)); put("id", item.id)
            })
        }
    }.toString()

    private fun decodeItems(json: String): List<TvItem> = runCatching {
        val array = JSONArray(json)
        (0 until array.length()).mapNotNull { i ->
            val item = array.optJSONObject(i) ?: return@mapNotNull null
            val headersJson = item.optJSONObject("headers") ?: JSONObject()
            val headers = buildMap { headersJson.keys().forEach { put(it, headersJson.optString(it)) } }
            val stream = item.optString("streamUrl")
            TvItem(item.optString("name"), item.optString("category"), stream,
                item.optString("logoUrl").takeIf { it.isNotBlank() && it != "null" },
                item.optString("tvgId").takeIf { it.isNotBlank() && it != "null" },
                headers = headers, id = item.optString("id", ChannelClassifier.stableId(null, stream)))
        }
    }.getOrDefault(emptyList())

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
            val fmt = java.text.SimpleDateFormat("yyyyMMddHHmmss Z", java.util.Locale.US)
            fmt.parse(value.trim())?.time ?: 0L
        }.getOrDefault(0L)
    }
}
