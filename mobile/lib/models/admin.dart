class AdminDomain {
  final String name;
  final int aliases;
  final int mailboxes;
  final bool active;

  AdminDomain({
    required this.name,
    this.aliases = 0,
    this.mailboxes = 0,
    this.active = true,
  });

  factory AdminDomain.fromJson(Map<String, dynamic> json) {
    bool toBool(dynamic v) {
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) return v == '1' || v.toLowerCase() == 'active';
      return false;
    }

    return AdminDomain(
      name: (json['domain_name'] ?? json['domain'] ?? '') as String,
      aliases: (json['aliases'] as num?)?.toInt() ?? 0,
      mailboxes: (json['mailboxes'] as num?)?.toInt() ?? 0,
      active: toBool(json['active']),
    );
  }
}

class AdminMailbox {
  final String username;
  final String name;
  final int quota;
  final bool active;
  final String domain;
  final String localPart;
  final int messages;
  final int used;

  AdminMailbox({
    required this.username,
    this.name = '',
    this.quota = 0,
    this.active = true,
    this.domain = '',
    this.localPart = '',
    this.messages = 0,
    this.used = 0,
  });

  factory AdminMailbox.fromJson(Map<String, dynamic> json) {
    bool toBool(dynamic v) {
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) return v == '1' || v.toLowerCase() == 'active';
      return false;
    }

    return AdminMailbox(
      username: (json['username'] ?? '') as String,
      name: (json['name'] ?? '') as String,
      quota: (json['quota'] as num?)?.toInt() ?? 0,
      active: toBool(json['active']),
      domain: (json['domain'] ?? '') as String,
      localPart: (json['local_part'] ?? '') as String,
      messages: (json['messages'] as num?)?.toInt() ?? 0,
      used: (json['used'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminAlias {
  final int id;
  final String address;
  final String goto;
  final bool active;
  final String domain;

  AdminAlias({
    required this.id,
    this.address = '',
    this.goto = '',
    this.active = true,
    this.domain = '',
  });

  factory AdminAlias.fromJson(Map<String, dynamic> json) {
    bool toBool(dynamic v) {
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) return v == '1' || v.toLowerCase() == 'active';
      return false;
    }

    return AdminAlias(
      id: (json['id'] as num?)?.toInt() ?? 0,
      address: (json['address'] ?? '') as String,
      goto: (json['goto'] ?? '') as String,
      active: toBool(json['active']),
      domain: (json['domain'] ?? '') as String,
    );
  }
}
