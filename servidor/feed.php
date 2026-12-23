<?php
/**
 * feed.php - contenido de YouTube para la app TuTV.
 *
 * Súbelo a la raíz de tutv.com.ve (queda en https://tutv.com.ve/feed.php).
 * Funciona solo: guarda el resultado 30 minutos y la app descarga ese archivo,
 * así que los usuarios no gastan cuota de YouTube, sean los que sean.
 *
 * - Sin configurar nada usa los RSS públicos de YouTube.
 * - Opcional: pega abajo una clave de YouTube Data API v3 para usar la API
 *   oficial (más estable). Este archivo se ejecuta en el servidor: nadie
 *   puede leer la clave desde fuera.
 *
 * Requiere PHP 7.2 o superior (cualquier hosting con cPanel lo trae).
 */

const CHANNEL_ID   = 'UC3SufEA0bbmqewmUh5k_guw';
const YT_API_KEY   = '';     // opcional, déjalo vacío para no usar la API
const CACHE_MINUTES = 30;
const RECENT_MAX    = 30;
const PER_PLAYLIST  = 30;
const MAX_PAGES     = 3;     // páginas de 50 videos por lista (solo modo API)
const UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36';

function http_get($url, $headers = array()) {
    if (isset($GLOBALS['HTTP_STUB'])) {
        return call_user_func($GLOBALS['HTTP_STUB'], $url, $headers);
    }
    $h = array_merge(array('User-Agent: ' . UA), $headers);
    if (function_exists('curl_init')) {
        $ch = curl_init($url);
        curl_setopt_array($ch, array(
            CURLOPT_RETURNTRANSFER => true, CURLOPT_FOLLOWLOCATION => true,
            CURLOPT_TIMEOUT => 25, CURLOPT_CONNECTTIMEOUT => 10,
            CURLOPT_ENCODING => '', CURLOPT_HTTPHEADER => $h,
        ));
        $body = curl_exec($ch);
        $code = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
        $err = curl_error($ch);
        curl_close($ch);
        if ($body === false || $code >= 400) {
            throw new Exception("HTTP $code $err");
        }
        return $body;
    }
    $ctx = stream_context_create(array('http' => array(
        'method' => 'GET', 'header' => implode("\r\n", $h), 'timeout' => 25, 'ignore_errors' => true)));
    $body = @file_get_contents($url, false, $ctx);
    if ($body === false) {
        throw new Exception('No se pudo leer la dirección');
    }
    if (isset($http_response_header[0]) && preg_match('#\s(\d{3})\s#', $http_response_header[0], $m) && (int) $m[1] >= 400) {
        throw new Exception('HTTP ' . $m[1]);
    }
    return $body;
}

/* ------------------------- modo sin clave (RSS) ------------------------- */

function rss($query) {
    $xml = @simplexml_load_string(http_get('https://www.youtube.com/feeds/videos.xml?' . $query));
    if (!$xml) {
        throw new Exception('RSS inválido');
    }
    $out = array();
    foreach ($xml->entry as $e) {
        $yt = $e->children('yt', true);
        $id = (string) $yt->videoId;
        if ($id === '') {
            continue;
        }
        $title = trim((string) $e->title);
        $out[] = array('id' => $id, 'title' => $title !== '' ? $title : 'Sin título', 'published' => (string) $e->published);
    }
    return $out;
}

function recent_rss() {
    try {
        $v = rss('playlist_id=UULF' . substr(CHANNEL_ID, 2));   // solo videos: sin directos ni Shorts
        if ($v) {
            return array_slice($v, 0, RECENT_MAX);
        }
    } catch (Exception $e) {
    }
    return array_slice(rss('channel_id=' . CHANNEL_ID), 0, RECENT_MAX);
}

function yt_text($t) {
    if (is_array($t)) {
        if (isset($t['simpleText']) && is_string($t['simpleText'])) {
            return $t['simpleText'];
        }
        if (isset($t['runs']) && is_array($t['runs'])) {
            $s = '';
            foreach ($t['runs'] as $r) {
                if (is_array($r) && isset($r['text'])) {
                    $s .= $r['text'];
                }
            }
            return $s !== '' ? $s : null;
        }
    }
    return null;
}

function walk_playlists($n, &$found) {
    if (!is_array($n)) {
        return;
    }
    $pid = null;
    $title = null;
    if (isset($n['playlistId']) && is_string($n['playlistId']) && isset($n['title'])) {
        $pid = $n['playlistId'];
        $title = yt_text($n['title']);
    } elseif (isset($n['contentId']) && is_string($n['contentId']) && isset($n['contentType'])
        && strpos((string) $n['contentType'], 'PLAYLIST') !== false) {
        $pid = $n['contentId'];
        if (isset($n['metadata']['lockupMetadataViewModel']['title']['content'])) {
            $title = (string) $n['metadata']['lockupMetadataViewModel']['title']['content'];
        }
    }
    if ($pid && $title && !isset($found[$pid])) {
        $found[$pid] = $title;
    }
    foreach ($n as $v) {
        walk_playlists($v, $found);
    }
}

function scrape_playlists() {
    $html = http_get('https://www.youtube.com/channel/' . CHANNEL_ID . '/playlists?view=1&sort=lad&hl=es',
        array('Accept-Language: es-VE,es;q=0.9', 'Cookie: SOCS=CAI; CONSENT=YES+1'));
    $p = strpos($html, 'ytInitialData');
    if ($p === false) {
        return array();
    }
    $s = strpos($html, '{', $p);
    $e = strpos($html, '</script>', $s === false ? 0 : $s);
    if ($s === false || $e === false) {
        return array();
    }
    $json = rtrim(substr($html, $s, $e - $s), "; \t\r\n");
    $data = json_decode($json, true);
    $found = array();
    walk_playlists($data, $found);
    return $found;
}

function playlists_rss() {
    $out = array();
    foreach (scrape_playlists() as $pid => $title) {
        try {
            $v = rss('playlist_id=' . $pid);
        } catch (Exception $e) {
            continue;
        }
        if ($v) {
            $out[] = array('id' => $pid, 'title' => $title, 'videos' => array_slice($v, 0, PER_PLAYLIST));
        }
    }
    return $out;
}

/* ------------------------- modo API (opcional) ------------------------- */

function api_call($path, $params) {
    $params['key'] = YT_API_KEY;
    $d = json_decode(http_get('https://www.googleapis.com/youtube/v3/' . $path . '?' . http_build_query($params),
        array('Accept: application/json')), true);
    if (!is_array($d)) {
        throw new Exception('Respuesta inválida de la API');
    }
    return $d;
}

function playlist_items($pid, $maxPages) {
    $items = array();
    $token = null;
    for ($i = 0; $i < $maxPages; $i++) {
        $p = array('part' => 'snippet,contentDetails,status', 'playlistId' => $pid, 'maxResults' => 50);
        if ($token) {
            $p['pageToken'] = $token;
        }
        $d = api_call('playlistItems', $p);
        $items = array_merge($items, isset($d['items']) ? $d['items'] : array());
        $token = isset($d['nextPageToken']) ? $d['nextPageToken'] : null;
        if (!$token) {
            break;
        }
    }
    return $items;
}

function clean_items($items) {
    $out = array();
    foreach ($items as $it) {
        $st = isset($it['status']['privacyStatus']) ? $it['status']['privacyStatus'] : 'public';
        if ($st !== 'public') {
            continue;
        }
        $sn = isset($it['snippet']) ? $it['snippet'] : array();
        $title = isset($sn['title']) ? $sn['title'] : '';
        if (in_array($title, array('Private video', 'Deleted video', 'Video privado', 'Video eliminado'), true)) {
            continue;
        }
        $vid = isset($sn['resourceId']['videoId']) ? $sn['resourceId']['videoId'] : null;
        if (!$vid) {
            continue;
        }
        $added = isset($sn['publishedAt']) ? $sn['publishedAt'] : '';
        $pub = isset($it['contentDetails']['videoPublishedAt']) ? $it['contentDetails']['videoPublishedAt'] : $added;
        $out[] = array('id' => $vid, 'title' => $title, 'published' => $pub, 'added' => $added);
    }
    return $out;
}

function strip_video($v) {
    return array('id' => $v['id'], 'title' => $v['title'], 'published' => $v['published']);
}

function recent_api() {
    try {
        $vids = clean_items(playlist_items('UULF' . substr(CHANNEL_ID, 2), 1));
    } catch (Exception $e) {
        $vids = clean_items(playlist_items('UU' . substr(CHANNEL_ID, 2), 1));
        $live = array();
        foreach (array_chunk($vids, 50) as $chunk) {
            $ids = implode(',', array_map(function ($v) { return $v['id']; }, $chunk));
            $d = api_call('videos', array('part' => 'liveStreamingDetails', 'id' => $ids));
            foreach (isset($d['items']) ? $d['items'] : array() as $it) {
                if (isset($it['liveStreamingDetails'])) {
                    $live[$it['id']] = true;
                }
            }
        }
        $vids = array_values(array_filter($vids, function ($v) use ($live) { return !isset($live[$v['id']]); }));
    }
    return array_map('strip_video', array_slice($vids, 0, RECENT_MAX));
}

function playlists_api() {
    $lists = array();
    $token = null;
    do {
        $p = array('part' => 'snippet', 'channelId' => CHANNEL_ID, 'maxResults' => 50);
        if ($token) {
            $p['pageToken'] = $token;
        }
        $d = api_call('playlists', $p);
        $lists = array_merge($lists, isset($d['items']) ? $d['items'] : array());
        $token = isset($d['nextPageToken']) ? $d['nextPageToken'] : null;
    } while ($token);
    $out = array();
    foreach ($lists as $pl) {
        $title = trim(isset($pl['snippet']['title']) ? $pl['snippet']['title'] : '');
        try {
            $vids = clean_items(playlist_items($pl['id'], MAX_PAGES));
        } catch (Exception $e) {
            continue;
        }
        if (!$vids || $title === '') {
            continue;
        }
        usort($vids, function ($a, $b) { return strcmp($b['added'], $a['added']); });
        $out[] = array('id' => $pl['id'], 'title' => $title, 'modified' => $vids[0]['added'],
            'videos' => array_map('strip_video', array_slice($vids, 0, PER_PLAYLIST)));
    }
    usort($out, function ($a, $b) { return strcmp($b['modified'], $a['modified']); });   // más reciente primero
    foreach ($out as &$o) {
        unset($o['modified']);
    }
    return $out;
}

/* ------------------------- generar y servir ------------------------- */

function generate() {
    $rec = array();
    $lists = array();
    $mode = 'rss';
    if (YT_API_KEY !== '') {
        try {
            $rec = recent_api();
            $lists = playlists_api();
            $mode = 'api';
        } catch (Exception $e) {
            $rec = array();
            $lists = array();
        }
    }
    if (!$rec) {
        $rec = recent_rss();
        $lists = playlists_rss();
        $mode = 'rss';
    }
    if (!$rec) {
        throw new Exception('Sin videos recientes');
    }
    return array('generated_at' => gmdate('Y-m-d\TH:i:s\Z'), 'channel_id' => CHANNEL_ID, 'mode' => $mode,
        'recent' => $rec, 'playlists' => $lists);
}

function send_json($json, $stale = false) {
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: public, max-age=300');
    if ($stale) {
        header('X-Feed-Stale: 1');
    }
    echo $json;
}

$dir = is_writable(__DIR__) ? __DIR__ : sys_get_temp_dir();
$cache = $dir . '/tutv-feed-cache.json';
$ttl = CACHE_MINUTES * 60;

if (is_file($cache) && (time() - filemtime($cache)) < $ttl) {
    send_json(file_get_contents($cache));
    exit;
}

$lock = @fopen($dir . '/tutv-feed.lock', 'c');
if ($lock && !flock($lock, LOCK_EX | LOCK_NB)) {
    // Otro visitante la está actualizando: sirve la copia anterior o espera.
    if (is_file($cache)) {
        send_json(file_get_contents($cache), true);
        exit;
    }
    flock($lock, LOCK_EX);
    if (is_file($cache)) {
        send_json(file_get_contents($cache));
        exit;
    }
}

try {
    $json = json_encode(generate(), JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE);
    if ($json === false) {
        throw new Exception('No se pudo codificar el JSON');
    }
    $tmp = $cache . '.' . getmypid() . '.tmp';
    file_put_contents($tmp, $json);
    @rename($tmp, $cache);
    send_json($json);
} catch (Exception $e) {
    if (is_file($cache)) {
        @touch($cache, time() - $ttl + 120);   // reintenta en 2 minutos
        send_json(file_get_contents($cache), true);
    } else {
        http_response_code(503);
        header('Content-Type: application/json; charset=utf-8');
        echo json_encode(array('error' => 'feed_no_disponible'));
    }
}
