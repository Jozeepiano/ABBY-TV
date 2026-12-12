package com.espoirtv.app

import org.json.JSONObject
import java.util.Locale

enum class ChannelCategory(val key: String) {
    MOVIES("movies"), SERIES("series"), KIDS("kids"), MUSIC("music"),
    SPORTS("sports"), NEWS("news"), OTHER("other")
}

object ChannelClassifier {
    val defaultKeywords: Map<ChannelCategory, List<String>> = mapOf(
        ChannelCategory.MOVIES to listOf("movie", "movies", "cinema", "film", "films", "filamu", "cine", "kino"),
        ChannelCategory.SERIES to listOf("series", "serie", "séries", "novela", "drama", "telenovela", "tamthilia"),
        ChannelCategory.KIDS to listOf("kids", "kid", "children", "enfants", "junior", "cartoon", "toon", "watoto", "baby"),
        ChannelCategory.MUSIC to listOf("music", "musique", "muziki", "hits", "mtv", "clip", "radio tv", "gospel", "rumba"),
        ChannelCategory.SPORTS to listOf("sport", "sports", "football", "soccer", "foot", "match", "supersport", "goal", "ligi"),
        ChannelCategory.NEWS to listOf("news", "info", "habari", "journal")
    )

    fun fromConfig(config: JSONObject?): Map<ChannelCategory, List<String>> {
        val result = defaultKeywords.toMutableMap()
        val source = config?.optJSONObject("categoryKeywords") ?: return result
        ChannelCategory.values().forEach { category ->
            val array = source.optJSONArray(category.key) ?: return@forEach
            val words = (0 until array.length()).map { array.optString(it).trim().lowercase(Locale.ROOT) }.filter { it.isNotBlank() }
            if (words.isNotEmpty()) result[category] = words
        }
        return result
    }

    fun classify(groupTitle: String?, channelName: String, keywords: Map<ChannelCategory, List<String>> = defaultKeywords): ChannelCategory {
        val group = groupTitle.orEmpty().trim()
        if (group.isNotEmpty()) {
            val fromGroup = match(group, keywords)
            if (fromGroup != ChannelCategory.OTHER) return fromGroup
        }
        return match(channelName, keywords)
    }

    private fun match(value: String, keywords: Map<ChannelCategory, List<String>>): ChannelCategory {
        val normalized = value.lowercase(Locale.ROOT)
        val priority = listOf(ChannelCategory.MOVIES, ChannelCategory.SERIES, ChannelCategory.KIDS,
            ChannelCategory.MUSIC, ChannelCategory.SPORTS, ChannelCategory.NEWS)
        return priority.firstOrNull { category ->
            keywords[category].orEmpty().any { keyword ->
                val word = keyword.lowercase(Locale.ROOT)
                if (word.contains(' ')) normalized.contains(word)
                else Regex("(^|[^\\p{L}\\p{N}])" + Regex.escape(word) + "([^\\p{L}\\p{N}]|$)", RegexOption.IGNORE_CASE).containsMatchIn(normalized)
            }
        } ?: ChannelCategory.OTHER
    }

    fun stableId(tvgId: String?, streamUrl: String): String =
        tvgId?.trim()?.takeIf { it.isNotEmpty() }?.lowercase(Locale.ROOT) ?: streamUrl.trim().lowercase(Locale.ROOT)

    fun filter(items: List<TvItem>, category: ChannelCategory): List<TvItem> =
        if (category == ChannelCategory.OTHER) items.filter { it.category == category.key }
        else items.filter { it.category == category.key }
}
