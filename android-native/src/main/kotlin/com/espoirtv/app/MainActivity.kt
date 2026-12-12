package com.espoirtv.app

import android.os.Bundle
import android.app.Activity
import androidx.appcompat.app.AppCompatActivity
import androidx.appcompat.app.AppCompatDelegate
import androidx.core.os.LocaleListCompat
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.Image
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.viewinterop.AndroidView
import androidx.media3.common.MediaItem
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import androidx.media3.datasource.DefaultHttpDataSource
import androidx.media3.ui.PlayerView
import androidx.compose.foundation.focusGroup
import androidx.compose.foundation.focusable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.key.*
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.navigation.NavHostController
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import kotlinx.coroutines.delay

class MainActivity : AppCompatActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent { EspoirTheme { EspoirApp() } }
    }
}

private data class NavEntry(val route: String, val label: Int, val icon: androidx.compose.ui.graphics.vector.ImageVector)
private val navEntries = listOf(
    NavEntry("home", R.string.home, Icons.Default.Home),
    NavEntry("live", R.string.live_tv, Icons.Default.Tv),
    NavEntry("movies", R.string.movies, Icons.Default.Movie),
    NavEntry("series", R.string.series, Icons.Default.PlayCircle),
    NavEntry("sports", R.string.sports, Icons.Default.SportsSoccer),
    NavEntry("kids", R.string.kids, Icons.Default.ChildCare),
    NavEntry("music", R.string.music, Icons.Default.MusicNote),
    NavEntry("settings", R.string.settings, Icons.Default.Settings)
)
private val categoryEntries = listOf(
    NavEntry("live", R.string.live_tv, Icons.Default.Tv),
    NavEntry("movies", R.string.movies, Icons.Default.Movie),
    NavEntry("series", R.string.series, Icons.Default.PlayCircle),
    NavEntry("sports", R.string.sports, Icons.Default.SportsSoccer),
    NavEntry("kids", R.string.kids, Icons.Default.ChildCare),
    NavEntry("music", R.string.music, Icons.Default.MusicNote)
)
private val categoryColors = listOf(
    Color(0xFF087BFF), Color(0xFF8500D9), Color(0xFF00A85A),
    Color(0xFFFF8500), Color(0xFFE60078), Color(0xFF00AFC1)
)

@Composable
private fun EspoirTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = darkColorScheme(
            background = Color(0xFF030A19), surface = Color(0xFF10182B),
            primary = Color(0xFFFFC400), onBackground = Color.White, onSurface = Color.White
        ),
        content = content
    )
}

@Composable
private fun EspoirApp() {
    val nav = rememberNavController()
    var exitDialog by remember { mutableStateOf(false) }
    val backStack by nav.currentBackStackEntryAsState()
    val route = backStack?.destination?.route ?: "home"
    val activityContext = androidx.compose.ui.platform.LocalContext.current
    BackHandler {
        if (route == "home") exitDialog = true else nav.popBackStack()
    }
    if (exitDialog) AlertDialog(
        onDismissRequest = { exitDialog = false },
        title = { Text(stringResource(R.string.exit_title)) },
        text = { Text(stringResource(R.string.exit_message)) },
        confirmButton = { TextButton(onClick = { exitDialog = false }) { Text(stringResource(R.string.stay)) } },
        dismissButton = { TextButton(onClick = { exitDialog = false; (activityContext as? Activity)?.finish() }) { Text(stringResource(R.string.exit)) } },
        containerColor = Color(0xFF18223A), titleContentColor = Color.White, textContentColor = Color.LightGray
    )
    NavHost(navController = nav, startDestination = "home") {
        composable("home") { HomeScreen(route, nav) }
        listOf("live", "movies", "series", "sports", "kids", "music").forEach { key ->
            composable(key) { NativeCategoryScreen(key, nav) }
        }
        composable("settings") { SettingsScreen(nav) }
        composable("recommended") { RecommendedScreen(nav) }
        composable("seriesDetail/{title}/{stream}/{headers}") { entry -> SeriesDetailScreen(entry.arguments?.getString("title").orEmpty(), entry.arguments?.getString("stream").orEmpty(), entry.arguments?.getString("headers").orEmpty(), nav) }
        composable("detail/{title}/{stream}/{headers}") { entry -> DetailScreen(entry.arguments?.getString("title").orEmpty(), entry.arguments?.getString("stream").orEmpty(), entry.arguments?.getString("headers").orEmpty(), nav) }
        composable("player/{title}/{stream}/{headers}") { entry -> NativePlayerScreen(entry.arguments?.getString("title").orEmpty(), entry.arguments?.getString("stream").orEmpty(), entry.arguments?.getString("headers").orEmpty(), nav) }
    }
}

@Composable
private fun TopNavigation(active: String, onSelect: (String) -> Unit) {
    val width = LocalConfiguration.current.screenWidthDp
    LazyRow(
        modifier = Modifier.fillMaxWidth().background(Color(0xFF030A19)).focusGroup(),
        contentPadding = PaddingValues(horizontal = 18.dp, vertical = 8.dp),
        horizontalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        items(navEntries) { entry ->
            val selected = active == entry.route
            var focused by remember { mutableStateOf(false) }
            val scale by animateFloatAsState(if (focused) 1.09f else 1f, label = "top-focus")
            Row(
                modifier = Modifier.scale(scale).shadow(if (focused) 12.dp else 0.dp, RoundedCornerShape(14.dp))
                    .background(if (selected) Color(0xFFFFC400) else Color(0xFF111A2C), RoundedCornerShape(14.dp))
                    .border(if (focused) 2.dp else 0.dp, if (focused) Color.White else Color.Transparent, RoundedCornerShape(14.dp))
                    .onFocusChanged { focused = it.isFocused }
                    .focusable()
                    .clickable { onSelect(entry.route) }
                    .padding(horizontal = if (width < 600) 12.dp else 18.dp, vertical = 10.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Icon(entry.icon, null, tint = if (selected) Color.Black else Color.White, modifier = Modifier.size(22.dp))
                Spacer(Modifier.width(7.dp))
                Text(stringResource(entry.label), color = if (selected) Color.Black else Color.White, fontSize = 15.sp, fontWeight = FontWeight.Bold)
            }
        }
    }
}

@Composable
private fun HomeScreen(active: String, nav: NavHostController) {
    val first = remember { FocusRequester() }
    val context = androidx.compose.ui.platform.LocalContext.current
    var recommendedItems by remember { mutableStateOf<List<TvItem>>(emptyList()) }
    LaunchedEffect(Unit) {
        delay(180)
        runCatching { first.requestFocus() }
        recommendedItems = runCatching { NativeContentRepository.getRecommended(context) }.getOrDefault(emptyList())
    }
    val mobile = LocalConfiguration.current.screenWidthDp < 600
    LazyColumn(
        modifier = Modifier.fillMaxSize().background(Color(0xFF030A19)),
        contentPadding = PaddingValues(bottom = 28.dp)
    ) {
        item { TopNavigation(active) { nav.navigate(it) { launchSingleTop = true } } }
        item {
            Box(
                Modifier.fillMaxWidth().padding(horizontal = 18.dp, vertical = 8.dp)
                    .height(if (mobile) 190.dp else 260.dp)
                    .background(Color(0xFF07142C), RoundedCornerShape(20.dp))
                    .padding(22.dp),
                contentAlignment = Alignment.CenterStart
            ) {
                Image(painter = painterResource(R.drawable.espoir_tv_banner), contentDescription = null, contentScale = ContentScale.Crop, modifier = Modifier.fillMaxSize().clip(RoundedCornerShape(20.dp)))
                Box(Modifier.fillMaxSize().background(Brush.horizontalGradient(listOf(Color(0xDD03112B), Color(0x55031328), Color.Transparent)), RoundedCornerShape(20.dp)))
                Column(Modifier.fillMaxWidth(0.72f), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("ESPOIR TV", fontSize = if (mobile) 29.sp else 46.sp, fontWeight = FontWeight.Black, color = Color.White)
                    Text(stringResource(R.string.tagline), fontSize = if (mobile) 15.sp else 23.sp, color = Color(0xFFFFD22D), fontWeight = FontWeight.Bold)
                    Text(stringResource(R.string.welcome), fontSize = 14.sp, color = Color.White)
                }
                Text("✦", Modifier.align(Alignment.TopEnd), color = Color(0xFFFFC400), fontSize = 60.sp)
            }
        }
        item {
            val columns = if (mobile) 2 else 6
            Column(Modifier.padding(horizontal = 18.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                categoryEntries.chunked(columns).forEachIndexed { rowIndex, row ->
                    Row(horizontalArrangement = Arrangement.spacedBy(12.dp), modifier = Modifier.fillMaxWidth()) {
                        row.forEachIndexed { index, entry ->
                            CategoryTile(entry, categoryColors[categoryEntries.indexOf(entry)], Modifier.weight(1f)
                                .then(if (rowIndex == 0 && index == 0) Modifier.focusRequester(first) else Modifier)
                            ) { nav.navigate(entry.route) { launchSingleTop = true } }
                        }
                        if (row.size < columns) repeat(columns - row.size) { Spacer(Modifier.weight(1f)) }
                    }
                }
            }
        }
        item {
            val posters = recommendedItems.map { item ->
                Poster(item.name, item.category, categoryColor(item.category), item.id, item)
            }
            ContentRow(stringResource(R.string.recommended), posters, onSeeAll = { nav.navigate("recommended") }) { poster ->
                val item = poster.item ?: return@ContentRow
                val title = android.net.Uri.encode(item.name)
                val stream = android.net.Uri.encode(item.streamUrl)
                val headers = android.net.Uri.encode(org.json.JSONObject(item.headers).toString())
                when (item.category) {
                    "movies" -> nav.navigate("detail/$title/$stream/$headers")
                    "series" -> nav.navigate("seriesDetail/$title/$stream/$headers")
                    else -> nav.navigate("player/$title/$stream/$headers")
                }
            }
        }
    }
}

@Composable
private fun CategoryTile(entry: NavEntry, color: Color, modifier: Modifier = Modifier, onClick: () -> Unit) {
    var focused by remember { mutableStateOf(false) }
    val scale by animateFloatAsState(if (focused) 1.09f else 1f, label = "tile-focus")
    Column(
        modifier = modifier.padding(vertical = 3.dp).scale(scale)
            .shadow(if (focused) 14.dp else 2.dp, RoundedCornerShape(18.dp))
            .background(Brush.verticalGradient(listOf(color, color.copy(alpha = .68f))), RoundedCornerShape(18.dp))
            .border(if (focused) 3.dp else 0.dp, if (focused) Color.White else Color.Transparent, RoundedCornerShape(18.dp))
            .onFocusChanged { focused = it.isFocused }
            .focusable()
            .clickable(onClick = onClick)
            .heightIn(min = 94.dp).padding(14.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Icon(entry.icon, null, tint = Color.White, modifier = Modifier.size(32.dp))
        Spacer(Modifier.height(7.dp))
        Text(stringResource(entry.label), color = Color.White, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold)
    }
}

private data class Poster(val title: String, val subtitle: String, val color: Color, val channelId: String? = null, val item: TvItem? = null)
private object SampleContent {
    val recommended = listOf(
        Poster("Love & Destiny", "Drama · Africa", Color(0xFF8B372F)),
        Poster("The Last Mission", "Action", Color(0xFF164C7A)),
        Poster("Final Match", "Sports", Color(0xFF184A85)),
        Poster("Wild Kingdom", "Documentary", Color(0xFF52652D)),
        Poster("Little Stars", "Kids", Color(0xFF8C4C9D)),
        Poster("Music Live", "Music", Color(0xFF167B89))
    )
    val popular = listOf(
        Poster("African Stories", "Series", Color(0xFF8C492A)),
        Poster("Family Time", "Family", Color(0xFF246B67)),
        Poster("World Football", "Sports", Color(0xFF285D9B)),
        Poster("Nature", "Documentary", Color(0xFF556F36))
    )
    val live = listOf("Boresha TV", "France 24", "TV5 Monde", "Africa News", "Sports Live", "Hope Channel")
    val movies = listOf("Action Premiere", "African Drama", "Family Weekend", "Classic Cinema")
    val series = listOf("City Stories", "Family Ties", "The Journey")
    val sports = listOf("Live fixtures", "Upcoming matches", "Highlights")
    val kids = listOf("Cartoons", "Learning time", "Kids music")
    val music = listOf("Afrobeat Live", "Gospel Mix", "Acoustic Sessions")
}

@Composable
private fun ContentRow(title: String, posters: List<Poster>, onSeeAll: (() -> Unit)? = null, onSelect: (Poster) -> Unit = {}) {
    Column(Modifier.padding(top = 22.dp)) {
        Text(title, Modifier.padding(horizontal = 20.dp, vertical = 8.dp), fontSize = 20.sp, fontWeight = FontWeight.Bold)
        LazyRow(contentPadding = PaddingValues(horizontal = 18.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            items(posters, key = { it.channelId ?: it.title }) { poster -> PosterCard(poster) { onSelect(poster) } }
            if (onSeeAll != null) item {
                var seeAllFocused by remember { mutableStateOf(false) }
                val seeAllScale by animateFloatAsState(if (seeAllFocused) 1.08f else 1f, label = "see-all-focus")
                Column(Modifier.width(120.dp).height(145.dp).scale(seeAllScale)
                    .onFocusChanged { seeAllFocused = it.isFocused }
                    .border(if (seeAllFocused) 2.dp else 0.dp, if (seeAllFocused) Color.White else Color.Transparent, RoundedCornerShape(12.dp))
                    .focusable().clickable(onClick = onSeeAll)
                    .background(Color(0xFF151D30), RoundedCornerShape(12.dp)).padding(12.dp),
                    horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
                    Icon(Icons.Default.ArrowForward, null, tint = Color.White, modifier = Modifier.size(28.dp))
                    Text(stringResource(R.string.see_all), color = Color.White, fontSize = 14.sp, fontWeight = FontWeight.Bold)
                }
            }
        }
    }
}
private fun categoryColor(category: String): Color = when (category) {
    "movies" -> Color(0xFF8500D9); "series" -> Color(0xFF00A85A); "sports" -> Color(0xFFFF8500)
    "kids" -> Color(0xFFE60078); "music" -> Color(0xFF00AFC1); else -> Color(0xFF087BFF)
}
@Composable
private fun categoryLabel(category: String): String = when (category) {
    "movies" -> stringResource(R.string.movies); "series" -> stringResource(R.string.series)
    "sports" -> stringResource(R.string.sports); "kids" -> stringResource(R.string.kids)
    "music" -> stringResource(R.string.music); "news" -> stringResource(R.string.news)
    else -> stringResource(R.string.live_tv)
}

@Composable
private fun PosterCard(poster: Poster, onClick: () -> Unit = {}) {
    var focused by remember { mutableStateOf(false) }
    val scale by animateFloatAsState(if (focused) 1.08f else 1f, label = "poster-focus")
    Column(
        Modifier.width(142.dp).scale(scale).onFocusChanged { focused = it.isFocused }
            .focusable().clickable(onClick = onClick).padding(3.dp)
    ) {
        Box(
            Modifier.fillMaxWidth().height(100.dp).background(
                Brush.verticalGradient(listOf(poster.color, Color(0xFF10182B))), RoundedCornerShape(12.dp)
            ).border(if (focused) 3.dp else 0.dp, if (focused) Color.White else Color.Transparent, RoundedCornerShape(12.dp)),
            contentAlignment = Alignment.Center
        ) {
            Icon(Icons.Default.Movie, null, tint = Color.White.copy(alpha = .85f), modifier = Modifier.size(34.dp))
            Box(Modifier.align(Alignment.TopStart).padding(6.dp).background(categoryColor(poster.item?.category ?: "live"), RoundedCornerShape(6.dp)).padding(horizontal = 7.dp, vertical = 3.dp)) {
                Text(categoryLabel(poster.item?.category ?: "live"), color = Color.White, fontSize = 10.sp, fontWeight = FontWeight.Bold)
            }
            if (poster.item != null && poster.item.category !in setOf("movies", "series")) {
                Box(Modifier.align(Alignment.TopEnd).padding(6.dp).background(Color(0xFFE53935), RoundedCornerShape(6.dp)).padding(horizontal = 7.dp, vertical = 3.dp)) {
                    Text("● LIVE", color = Color.White, fontSize = 10.sp, fontWeight = FontWeight.Black)
                }
            }
        }
        Text(poster.title, Modifier.padding(top = 7.dp), fontSize = 14.sp, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
        Text(if (poster.item == null) poster.subtitle else stringResource(R.string.play_now), fontSize = 12.sp, color = Color.LightGray)
    }
}

@Composable
private fun CategoryScreen(route: String, nav: NavHostController) {
    val (title, list) = when (route) {
        "live" -> R.string.live_tv to SampleContent.live
        "movies" -> R.string.movies to SampleContent.movies
        "series" -> R.string.series to SampleContent.series
        "sports" -> R.string.sports to SampleContent.sports
        "kids" -> R.string.kids to SampleContent.kids
        else -> R.string.music to SampleContent.music
    }
    LazyColumn(Modifier.fillMaxSize().background(Color(0xFF030A19))) {
        item { TopNavigation(route) { nav.navigate(it) { launchSingleTop = true } } }
        item {
            Row(Modifier.fillMaxWidth().padding(22.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(stringResource(title), fontSize = 30.sp, fontWeight = FontWeight.Black)
                Spacer(Modifier.weight(1f))
                TextButton(onClick = { nav.navigate("home") { popUpTo("home") { inclusive = false } } }) { Text(stringResource(R.string.home)) }
            }
        }
        item {
            val subtitle = stringResourceForCategory(route)
            ContentRow(stringResource(R.string.featured), list.mapIndexed { i, s -> Poster(s, subtitle, categoryColors[i % categoryColors.size]) })
        }
        item { ContentRow(stringResource(R.string.recommended), SampleContent.recommended) }
        item { ContentRow(stringResource(R.string.popular), SampleContent.popular) }
    }
}

@Composable
private fun NativeCategoryScreen(route: String, nav: NavHostController) {
    val context = androidx.compose.ui.platform.LocalContext.current
    var items by remember(route) { mutableStateOf<List<TvItem>>(emptyList()) }
    var loading by remember(route) { mutableStateOf(true) }
    var selectedGroup by remember(route) { mutableStateOf("all") }
    LaunchedEffect(route) {
        loading = true
        runCatching { NativeContentRepository.load(context, route) }.onSuccess { items = it }
        loading = false
    }
    val liveFilters = listOf(
        "all" to R.string.all_categories,
        "news" to R.string.news,
        "sports" to R.string.sports,
        "movies" to R.string.movies,
        "series" to R.string.series,
        "kids" to R.string.kids,
        "music" to R.string.music
    )
    val visible = if (route == "live" && selectedGroup != "all") items.filter { it.category == selectedGroup } else items
    val titleId = when(route) { "live" -> R.string.live_tv; "movies" -> R.string.movies; "series" -> R.string.series; "sports" -> R.string.sports; "kids" -> R.string.kids; else -> R.string.music }
    LazyColumn(Modifier.fillMaxSize().background(Color(0xFF030A19)), contentPadding = PaddingValues(bottom = 24.dp)) {
        item { TopNavigation(route) { nav.navigate(it) { launchSingleTop = true } } }
        item {
            Row(Modifier.fillMaxWidth().padding(22.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(stringResource(titleId), fontSize = 30.sp, fontWeight = FontWeight.Black)
                Spacer(Modifier.weight(1f))
                Text(visible.size.toString() + " channels", color = Color.LightGray)
            }
        }
        if (route == "live") item {
            LazyRow(contentPadding = PaddingValues(horizontal = 18.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                items(liveFilters) { filter ->
                    val selected = selectedGroup == filter.first
                    TextButton(
                        onClick = { selectedGroup = filter.first },
                        modifier = Modifier.background(if (selected) Color(0xFFFFC400) else Color(0xFF151D30), RoundedCornerShape(20.dp))
                    ) {
                        Text(stringResource(filter.second), color = if (selected) Color.Black else Color.White, fontSize = 14.sp)
                    }
                }
            }
        }
        if (loading) item {
            Box(Modifier.fillMaxWidth().height(260.dp), contentAlignment = Alignment.Center) { CircularProgressIndicator() }
        } else if (visible.isEmpty()) item {
            Column(Modifier.fillMaxWidth().padding(32.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Icon(Icons.Default.TvOff, null, tint = Color.LightGray, modifier = Modifier.size(44.dp))
                Spacer(Modifier.height(12.dp))
                Text(stringResource(R.string.no_channels), color = Color.LightGray, fontSize = 16.sp)
            }
        } else {
            items(visible.chunked(6)) { channelRow ->
                ContentRow(
                    if (route == "live") stringResource(R.string.live_channels) else stringResource(R.string.featured),
                    channelRow.mapIndexed { index, channel ->
                        Poster(channel.name, channel.nowPlaying ?: channel.category, categoryColors[index % categoryColors.size], channel.id)
                    }
                ) { poster ->
                    val channel = visible.firstOrNull { it.id == poster.channelId } ?: return@ContentRow
                    val headers = android.net.Uri.encode(org.json.JSONObject(channel.headers).toString())
                    val title = android.net.Uri.encode(channel.name)
                    val stream = android.net.Uri.encode(channel.streamUrl)
                    if (route == "movies") nav.navigate("detail/" + title + "/" + stream + "/" + headers)
                    else nav.navigate("player/" + title + "/" + stream + "/" + headers)
                }
            }
        }
    }
}
@Composable
private fun stringResourceForCategory(route: String): String = when (route) {
    "live" -> stringResource(R.string.live_channels)
    "movies" -> stringResource(R.string.films)
    "series" -> stringResource(R.string.seasons_episodes)
    "sports" -> stringResource(R.string.matches_highlights)
    "kids" -> stringResource(R.string.kids_content)
    else -> stringResource(R.string.playlists)
}

@Composable
private fun RecommendedScreen(nav: NavHostController) {
    val context = androidx.compose.ui.platform.LocalContext.current
    var contentItems by remember { mutableStateOf<List<TvItem>>(emptyList()) }
    LaunchedEffect(Unit) { contentItems = runCatching { NativeContentRepository.getRecommended(context) }.getOrDefault(emptyList()) }
    LazyColumn(Modifier.fillMaxSize().background(Color(0xFF030A19))) {
        item { TopNavigation("home") { nav.navigate(it) { launchSingleTop = true } } }
        item { Text(stringResource(R.string.recommended), Modifier.padding(22.dp), fontSize = 30.sp, fontWeight = FontWeight.Black) }
        items(contentItems.chunked(4)) { group ->
            Row(Modifier.fillMaxWidth().padding(horizontal = 18.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                group.forEach { item ->
                    PosterCard(Poster(item.name, item.category, categoryColor(item.category), item.id, item), onClick = {
                        val title = android.net.Uri.encode(item.name)
                        val stream = android.net.Uri.encode(item.streamUrl)
                        val headers = android.net.Uri.encode(org.json.JSONObject(item.headers).toString())
                        when (item.category) {
                            "movies" -> nav.navigate("detail/$title/$stream/$headers")
                            "series" -> nav.navigate("seriesDetail/$title/$stream/$headers")
                            else -> nav.navigate("player/$title/$stream/$headers")
                        }
                    })
                }
            }
        }
        if (contentItems.isEmpty()) item { Text(stringResource(R.string.no_channels), Modifier.padding(24.dp), color = Color.LightGray) }
    }
}
@Composable
private fun SeriesDetailScreen(title: String, stream: String, headers: String, nav: NavHostController) {
    Column(Modifier.fillMaxSize().background(Color(0xFF030A19)).padding(24.dp), verticalArrangement = Arrangement.spacedBy(18.dp)) {
        TopNavigation("series") { nav.navigate(it) { launchSingleTop = true } }
        Text(title, fontSize = 30.sp, fontWeight = FontWeight.Black)
        Text(stringResource(R.string.series_stream_note), color = Color.LightGray, fontSize = 16.sp)
        Text(stringResource(R.string.seasons_episodes), fontSize = 20.sp, fontWeight = FontWeight.Bold)
        Text(stringResource(R.string.playlist_episode_note), color = Color.LightGray)
        Button(onClick = { nav.navigate("player/$title/$stream/$headers") }, modifier = Modifier.heightIn(min = 52.dp)) {
            Icon(Icons.Default.PlayArrow, null); Spacer(Modifier.width(8.dp)); Text(stringResource(R.string.continue_watching), fontSize = 16.sp)
        }
    }
}
@Composable
private fun DetailScreen(title: String, stream: String, headers: String, nav: NavHostController) {
    val context = androidx.compose.ui.platform.LocalContext.current
    var favorite by remember(title) { mutableStateOf(context.getSharedPreferences("espoir_favorites", 0).getBoolean(title, false)) }
    Column(Modifier.fillMaxSize().background(Color(0xFF030A19)).padding(24.dp), verticalArrangement = Arrangement.spacedBy(18.dp)) {
        TopNavigation("movies") { nav.navigate(it) { launchSingleTop = true } }
        Text(title, fontSize = 30.sp, fontWeight = FontWeight.Black)
        Box(Modifier.fillMaxWidth().weight(1f).background(Brush.linearGradient(listOf(Color(0xFF174B88), Color(0xFF11182A))), RoundedCornerShape(18.dp)), contentAlignment = Alignment.Center) { Icon(Icons.Default.Movie, null, modifier = Modifier.size(84.dp), tint = Color.White) }
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Button(onClick = { nav.navigate("player/" + title + "/" + stream + "/" + headers) }, modifier = Modifier.heightIn(min = 52.dp)) { Icon(Icons.Default.PlayArrow, null); Spacer(Modifier.width(8.dp)); Text(stringResource(R.string.play), fontSize = 16.sp) }
            OutlinedButton(onClick = { favorite = !favorite; context.getSharedPreferences("espoir_favorites", 0).edit().putBoolean(title, favorite).apply() }, modifier = Modifier.heightIn(min = 52.dp)) {
                Icon(if (favorite) Icons.Default.Favorite else Icons.Default.FavoriteBorder, null); Spacer(Modifier.width(8.dp)); Text(stringResource(R.string.add_favorites))
            }
        }
    }
}
@Composable
private fun NativePlayerScreen(title: String, stream: String, headersJson: String, nav: NavHostController) {
    val context = androidx.compose.ui.platform.LocalContext.current
    val headers = remember(headersJson) { runCatching {
        val json = org.json.JSONObject(headersJson)
        buildMap { json.keys().forEach { put(it, json.optString(it)) } }
    }.getOrDefault(emptyMap()) }
    val exo = remember(stream, headersJson) {
        val factory = DefaultHttpDataSource.Factory().setDefaultRequestProperties(headers)
        ExoPlayer.Builder(context).setMediaSourceFactory(DefaultMediaSourceFactory(factory)).build().apply {
            setMediaItem(MediaItem.fromUri(stream)); prepare(); playWhenReady = true
        }
    }
    DisposableEffect(exo) { onDispose { exo.release() } }
    Column(Modifier.fillMaxSize().background(Color.Black)) {
        Row(Modifier.fillMaxWidth().background(Color(0xFF111A2C)).padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
            TextButton(onClick = { nav.popBackStack() }) { Text(stringResource(R.string.back)) }
            Text(title, color = Color.White, fontSize = 18.sp, fontWeight = FontWeight.Bold)
        }
        AndroidView(factory = { PlayerView(it).apply { player = exo; useController = true } }, modifier = Modifier.fillMaxSize())
    }
}
@Composable
private fun SettingsScreen(nav: NavHostController) {
    Column(Modifier.fillMaxSize().background(Color(0xFF030A19)).verticalScroll(rememberScrollState()).padding(24.dp)) {
        TopNavigation("settings") { nav.navigate(it) { launchSingleTop = true } }
        Text(stringResource(R.string.settings), fontSize = 30.sp, fontWeight = FontWeight.Bold, modifier = Modifier.padding(vertical = 20.dp))
        Text(stringResource(R.string.language), fontSize = 18.sp)
        Text(stringResource(R.string.language_device_note), color = Color.LightGray, fontSize = 14.sp)
        listOf("English" to "en", "Français" to "fr", "Kiswahili" to "sw").forEach { (language, tag) ->
            var focused by remember { mutableStateOf(false) }
            Row(Modifier.fillMaxWidth().padding(vertical = 6.dp).background(Color(0xFF111A2C), RoundedCornerShape(12.dp))
                .onFocusChanged { focused = it.isFocused }.border(if (focused) 2.dp else 0.dp, Color.White, RoundedCornerShape(12.dp))
                .focusable().clickable { AppCompatDelegate.setApplicationLocales(LocaleListCompat.forLanguageTags(tag)) }.padding(16.dp)) { Text(language, fontSize = 16.sp) }
        }
    }
}
