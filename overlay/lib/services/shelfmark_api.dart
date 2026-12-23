part of 'api_service.dart';

class ShelfmarkException implements Exception {
  ShelfmarkException(this.status, this.body);
  final int status;
  final String body;

  @override
  String toString() => status == 403
      ? 'Your account is not allowed to request downloads'
      : 'Shelfmark error $status: ${body.length > 200 ? body.substring(0, 200) : body}';
}

/// Talks to the /api/shelfmark/* routes added to the Audiobookshelf server.
/// Reuses ApiService's own auth, so token refresh and custom headers apply.
extension ShelfmarkApi on ApiService {
  Uri _shelfmarkUri(String path, [Map<String, String>? query]) =>
      Uri.parse('$_cleanBaseUrl/api/shelfmark$path')
          .replace(queryParameters: query);

  Future<dynamic> _shelfmarkGet(String path,
      {Map<String, String>? query}) async {
    final r = await _authGet(_shelfmarkUri(path, query),
        timeout: const Duration(seconds: 120));
    if (r.statusCode != 200) throw ShelfmarkException(r.statusCode, r.body);
    return jsonDecode(r.body);
  }

  /// Full URL for a path the Shelfmark routes returned (e.g. a cover).
  String shelfmarkUrl(String path) => '$_cleanBaseUrl$path';

  /// False on BookOrbit servers, or when the server's allowlist excludes this user.
  Future<bool> shelfmarkCanDownload() async {
    if (isBookOrbit) return false;
    try {
      final j = await _shelfmarkGet('/me');
      return j['canDownload'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> shelfmarkSearch(String query) async {
    final j = await _shelfmarkGet('/search', query: {'q': query});
    return (j['books'] as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> shelfmarkReleases(
      String provider, String bookId) async {
    final j = await _shelfmarkGet('/releases',
        query: {'provider': provider, 'book_id': bookId});
    return (j['releases'] as List).cast<Map<String, dynamic>>();
  }

  Future<void> shelfmarkDownload(Map<String, dynamic> release) async {
    final r = await _authPost(
      _shelfmarkUri('/download'),
      body: jsonEncode(release),
      timeout: const Duration(seconds: 60),
    );
    if (r.statusCode != 200) throw ShelfmarkException(r.statusCode, r.body);
  }
}
