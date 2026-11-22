class DataPlan {
  final String id;
  final String name;
  final double price;
  final String validity;

  const DataPlan({
    required this.id,
    required this.name,
    required this.price,
    required this.validity,
  });

  factory DataPlan.fromJson(Map<String, dynamic> json) => DataPlan(
        id: json['plan_id']?.toString() ?? json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? json['plan_name']?.toString() ?? '',
        price: double.tryParse(json['price']?.toString() ?? '0') ?? 0,
        validity: json['validity']?.toString() ?? '',
      );
}

class CablePlan {
  final String id;
  final String name;
  final double price;

  const CablePlan({required this.id, required this.name, required this.price});

  factory CablePlan.fromJson(Map<String, dynamic> json) => CablePlan(
        id: json['plan_id']?.toString() ?? json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? json['bouquet_name']?.toString() ?? '',
        price: double.tryParse(json['price']?.toString() ?? '0') ?? 0,
      );
}

class MeterInfo {
  final String name;
  final String address;
  final String meterNumber;

  const MeterInfo({
    required this.name,
    required this.address,
    required this.meterNumber,
  });

  factory MeterInfo.fromJson(Map<String, dynamic> json) => MeterInfo(
        name: json['customer_name']?.toString() ?? json['name']?.toString() ?? '',
        address: json['address']?.toString() ?? '',
        meterNumber: json['meter_number']?.toString() ?? '',
      );
}

class DecoderInfo {
  final String name;
  final String iucNumber;
  final String currentPlan;

  const DecoderInfo({
    required this.name,
    required this.iucNumber,
    required this.currentPlan,
  });

  factory DecoderInfo.fromJson(Map<String, dynamic> json) => DecoderInfo(
        name: json['customer_name']?.toString() ?? json['name']?.toString() ?? '',
        iucNumber: json['iuc_number']?.toString() ?? '',
        currentPlan: json['current_bouquet']?.toString() ?? json['current_plan']?.toString() ?? '',
      );
}

class BillTransaction {
  final String requestId;
  final String type;
  final double amount;
  final String status;
  final String? token; // electricity token
  final DateTime createdAt;

  const BillTransaction({
    required this.requestId,
    required this.type,
    required this.amount,
    required this.status,
    this.token,
    required this.createdAt,
  });
}
