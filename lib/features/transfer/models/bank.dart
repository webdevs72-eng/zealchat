/// Bank Model
/// 
/// Represents a Nigerian bank for transfers

class Bank {
  final String id;
  final String name;
  final String code;
  final String? logo;

  Bank({
    required this.id,
    required this.name,
    required this.code,
    this.logo,
  });

  factory Bank.fromJson(Map<String, dynamic> json) {
    return Bank(
      id: json['id'] as String? ?? json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      code: json['code'] as String? ?? '',
      logo: json['logo'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'code': code,
      if (logo != null) 'logo': logo,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Bank && other.code == code;
  }

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => 'Bank(name: $name, code: $code)';
}
