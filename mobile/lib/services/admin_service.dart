import '../models/admin.dart';
import 'api_client.dart';

class AdminService {
  AdminService._();
  static final AdminService instance = AdminService._();

  // ---- Domains ----
  Future<List<AdminDomain>> listDomains() async {
    final res =
        await ApiClient.instance.get('/admin/domains') as Map<String, dynamic>;
    final list = (res['domains'] as List?) ?? [];
    return list
        .map((e) => AdminDomain.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> createDomain({
    required String domain,
    String? description,
    bool active = true,
  }) async {
    await ApiClient.instance.post(
      '/admin/domains',
      body: {
        'domain': domain,
        if (description != null) 'description': description,
        'active': active,
      },
    );
  }

  Future<void> deleteDomain(String name) async {
    await ApiClient.instance.delete(
      '/admin/domains/${Uri.encodeComponent(name)}',
    );
  }

  // ---- Mailboxes ----
  Future<List<AdminMailbox>> listMailboxes() async {
    final res =
        await ApiClient.instance.get('/admin/mailboxes')
            as Map<String, dynamic>;
    final list = (res['mailboxes'] as List?) ?? [];
    return list
        .map((e) => AdminMailbox.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> createMailbox({
    required String localPart,
    required String domain,
    required String name,
    required String password,
    int? quota,
  }) async {
    await ApiClient.instance.post(
      '/admin/mailboxes',
      body: {
        'localPart': localPart,
        'domain': domain,
        'name': name,
        'password': password,
        if (quota != null) 'quota': quota,
      },
    );
  }

  Future<void> deleteMailbox(String username) async {
    await ApiClient.instance.delete(
      '/admin/mailboxes/${Uri.encodeComponent(username)}',
    );
  }

  Future<void> updateMailboxPassword(String username, String password) async {
    await ApiClient.instance.post(
      '/admin/mailboxes/${Uri.encodeComponent(username)}/password',
      body: {'password': password},
    );
  }

  Future<void> setMailboxActive(String username, bool active) async {
    await ApiClient.instance.post(
      '/admin/mailboxes/${Uri.encodeComponent(username)}/active',
      body: {'active': active},
    );
  }

  // ---- Aliases ----
  Future<List<AdminAlias>> listAliases() async {
    final res =
        await ApiClient.instance.get('/admin/aliases') as Map<String, dynamic>;
    final list = (res['aliases'] as List?) ?? [];
    return list
        .map((e) => AdminAlias.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> createAlias({
    required String address,
    required String goto,
    bool active = true,
  }) async {
    await ApiClient.instance.post(
      '/admin/aliases',
      body: {'address': address, 'goto': goto, 'active': active},
    );
  }

  Future<void> deleteAlias(int id) async {
    await ApiClient.instance.delete('/admin/aliases/$id');
  }
}
