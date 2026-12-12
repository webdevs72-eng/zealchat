/// Canonical Provider IDs (matches backend exactly)
enum ProviderId {
  payscribe,
  vtung,
}

extension ProviderIdExtension on ProviderId {
  /// Backend API value
  String get value {
    switch (this) {
      case ProviderId.payscribe:
        return 'payscribe';
      case ProviderId.vtung:
        return 'vtung';
    }
  }
  
  /// User-facing display name
  String get displayName {
    switch (this) {
      case ProviderId.payscribe:
        return 'Payscribe';
      case ProviderId.vtung:
        return 'VTU.ng';
    }
  }
  
  /// Parse from backend string value
  static ProviderId? fromString(String value) {
    switch (value) {
      case 'payscribe':
        return ProviderId.payscribe;
      case 'vtung':
        return ProviderId.vtung;
      default:
        return null;
    }
  }
}

/// Environment types
enum Environment {
  sandbox,
  live,
}

extension EnvironmentExtension on Environment {
  /// Backend API value
  String get value {
    switch (this) {
      case Environment.sandbox:
        return 'sandbox';
      case Environment.live:
        return 'live';
    }
  }
  
  /// User-facing display name
  String get displayName {
    switch (this) {
      case Environment.sandbox:
        return 'Sandbox (Test)';
      case Environment.live:
        return 'Live (Production)';
    }
  }
  
  /// Parse from backend string value
  static Environment? fromString(String value) {
    switch (value) {
      case 'sandbox':
        return Environment.sandbox;
      case 'live':
        return Environment.live;
      default:
        return null;
    }
  }
}
