import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_colors.dart';
import '../../config/spacing.dart';
import '../../models/message.dart';
import '../../services/mail_service.dart';
import '../../ui/empty_state.dart';
import '../../ui/message_tile.dart';

class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  final _search = TextEditingController();
  List<MessageSummary> _results = [];
  bool _loading = false;
  bool _searched = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    final q = _search.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _loading = true;
      _searched = true;
    });
    try {
      final res = await MailService.instance.globalSearch(q);
      _results = res.messages;
    } catch (_) {
      _results = [];
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search all mail')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(Spacing.lg),
            child: TextField(
              controller: _search,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _runSearch(),
              decoration: InputDecoration(
                hintText: 'Search across all folders...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _search.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _search.clear();
                          setState(() {
                            _results.clear();
                            _searched = false;
                          });
                        },
                      )
                    : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: _loading
                ? Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: context.appPrimary,
                    ),
                  )
                : _results.isEmpty && _searched
                ? EmptyState(
                    icon: Icons.search_off,
                    title: 'No results',
                    message: 'No messages matched "${_search.text}".',
                  )
                : _results.isEmpty
                ? EmptyState(
                    icon: Icons.search,
                    title: 'Search your mail',
                    message: 'Enter a term above to search across all folders.',
                  )
                : ListView.builder(
                    itemCount: _results.length,
                    itemBuilder: (context, i) {
                      final m = _results[i];
                      return Column(
                        children: [
                          MessageTile(
                            message: m,
                            onTap: () async {
                              final folder = m.folder ?? 'INBOX';
                              await context.push(
                                '/mail/folder/${Uri.encodeComponent(folder)}/message/${m.uid}',
                              );
                            },
                          ),
                          const Divider(height: 1, indent: 64),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
