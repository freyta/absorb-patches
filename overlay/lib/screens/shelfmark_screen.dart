import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ShelfmarkScreen extends StatefulWidget {
  const ShelfmarkScreen({super.key, required this.api});
  final ApiService api;

  @override
  State<ShelfmarkScreen> createState() => _ShelfmarkScreenState();
}

class _ShelfmarkScreenState extends State<ShelfmarkScreen> {
  final _ctrl = TextEditingController();
  List<Map<String, dynamic>> _books = [];
  bool _loading = false;
  bool _canDownload = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPermission();
  }

  Future<void> _loadPermission() async {
    final v = await widget.api.shelfmarkCanDownload();
    if (mounted) setState(() => _canDownload = v);
  }

  Future<void> _search() async {
    final q = _ctrl.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await widget.api.shelfmarkSearch(q);
      if (mounted) setState(() => _books = r);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Find a book')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _ctrl,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: 'Title and author',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                    icon: const Icon(Icons.search), onPressed: _search),
              ),
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: _books.length,
              itemBuilder: (context, i) {
                final b = _books[i];
                final authors = ((b['authors'] as List?) ?? []).join(', ');
                final cover = b['cover_url'] as String?;
                return ListTile(
                  leading: SizedBox(
                    width: 48,
                    height: 64,
                    child: cover == null
                        ? const Icon(Icons.book)
                        : Image.network(
                            widget.api.shelfmarkUrl(cover),
                            headers: widget.api.mediaHeaders,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.book),
                          ),
                  ),
                  title: Text('${b['title']}'),
                  subtitle: Text('$authors  ${b['publish_year'] ?? ''}'),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => _ReleasesPage(
                      api: widget.api,
                      book: b,
                      canDownload: _canDownload,
                    ),
                  )),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ReleasesPage extends StatefulWidget {
  const _ReleasesPage(
      {required this.api, required this.book, required this.canDownload});
  final ApiService api;
  final Map<String, dynamic> book;
  final bool canDownload;

  @override
  State<_ReleasesPage> createState() => _ReleasesPageState();
}

class _ReleasesPageState extends State<_ReleasesPage> {
  List<Map<String, dynamic>>? _releases;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.api.shelfmarkReleases(
          '${widget.book['provider']}', '${widget.book['provider_id']}');
      if (mounted) setState(() => _releases = r);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _request(Map<String, dynamic> rel) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Request this release?'),
        content: Text('${rel['title']}\n${rel['format']} · ${rel['size']}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Request')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.api.shelfmarkDownload(rel);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Requested')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final rels = _releases;
    return Scaffold(
      appBar: AppBar(title: Text('${widget.book['title']}')),
      body: _error != null
          ? Center(
              child: Padding(
                  padding: const EdgeInsets.all(16), child: Text(_error!)))
          : rels == null
              ? const Center(child: CircularProgressIndicator())
              : rels.isEmpty
                  ? const Center(child: Text('No matching releases found'))
                  : ListView.builder(
                      itemCount: rels.length,
                      itemBuilder: (context, i) {
                        final r = rels[i];
                        return ListTile(
                          title: Text(
                              '${(r['format'] ?? '?').toString().toUpperCase()} · ${r['size'] ?? '?'}'),
                          subtitle: Text(
                              '${r['indexer'] ?? r['source']} · seeders ${r['seeders'] ?? '?'}'),
                          trailing: widget.canDownload
                              ? FilledButton(
                                  onPressed: () => _request(r),
                                  child: const Text('Request'))
                              : null,
                        );
                      },
                    ),
    );
  }
}
