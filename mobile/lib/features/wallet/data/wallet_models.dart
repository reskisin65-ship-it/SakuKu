class WalletModel {
  WalletModel({
    required this.id,
    required this.name,
    required this.type,
    required this.initialBalance,
    required this.balance,
    required this.icon,
    required this.color,
    required this.isArchived,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      id: json['id'] as int,
      name: json['name'] as String,
      type: json['type'] as String,
      initialBalance: (json['initial_balance'] as num).toDouble(),
      balance: (json['balance'] as num).toDouble(),
      icon: json['icon'] as String?,
      color: json['color'] as String?,
      isArchived: json['is_archived'] as bool,
    );
  }

  final int id;
  final String name;
  final String type;
  final double initialBalance;
  final double balance;
  final String? icon;
  final String? color;
  final bool isArchived;
}

class WalletListResult {
  WalletListResult({required this.wallets, required this.totalBalance});

  factory WalletListResult.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    final wallets = data['wallets'] as List<dynamic>;
    return WalletListResult(
      wallets: wallets
          .map((item) => WalletModel.fromJson(item as Map<String, dynamic>))
          .toList(),
      totalBalance: (data['total_balance'] as num).toDouble(),
    );
  }

  final List<WalletModel> wallets;
  final double totalBalance;
}

class WalletTransferResult {
  WalletTransferResult({
    required this.transferGroupId,
    required this.fromWallet,
    required this.toWallet,
  });

  factory WalletTransferResult.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    return WalletTransferResult(
      transferGroupId: data['transfer_group_id'] as String,
      fromWallet: WalletModel.fromJson(
        data['from_wallet'] as Map<String, dynamic>,
      ),
      toWallet: WalletModel.fromJson(data['to_wallet'] as Map<String, dynamic>),
    );
  }

  final String transferGroupId;
  final WalletModel fromWallet;
  final WalletModel toWallet;
}
