class Budget {
  final String id;
  final String userId;
  final String name;
  final double amount;
  final String period;
  final DateTime startDate;
  final DateTime endDate;
  Budget({
    required this.id,
    required this.userId,
    required this.name,
    required this.amount,
    required this.period,
    required this.startDate,
    required this.endDate,
  });
  factory Budget.fromjson(Map<String, dynamic>json) {
    return Budget(
      id:json["id"] as String,
      userId:json['user_id'] as String,
      name:json['name'] as String,
      amount:(json['amount'] as num).toDouble(),
      period:json['period'] as String,
      startDate:DateTime.parse(json['start_date'] as String),
      endDate:DateTime.parse(json['end_date'] as String),
    );
  }
  Map<String, dynamic> tojson() {
    return {
      'id': id,
      'user_Id': userId,
      'name': name,
      'amount': amount,
      'period': period,
      'start_Date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
    };
  }
}