/**
 * Bill Payment Provider Interface
 * 
 * This interface defines the contract that all bill payment API providers must implement.
 * Supports VTPass, Clubkonnect, VTU.ng, and future providers.
 * 
 * Architecture: Provider Pattern + Factory Pattern
 */

export interface ApiCredentials {
  apiKey: string;
  secretKey?: string;
  publicKey?: string;
  baseUrl: string;
}

export interface AirtimeRequest {
  requestId: string;
  phone: string;
  network: string;
  amount: number;
}

export interface DataRequest {
  requestId: string;
  phone: string;
  network: string;
  planId: string;
  amount: number;
}

export interface CableRequest {
  requestId: string;
  smartcard: string;
  provider: string;
  packageId: string;
  amount: number;
}

export interface ElectricityRequest {
  requestId: string;
  meterNumber: string;
  disco: string;
  meterType: 'prepaid' | 'postpaid';
  amount: number;
}

export interface BettingRequest {
  requestId: string;
  customerId: string;
  provider: string;
  amount: number;
}

export interface ValidationRequest {
  identifier: string; // meter number, smartcard, etc.
  serviceType: string; // disco name, cable provider, etc.
}

export interface ValidationResponse {
  isValid: boolean;
  customerName?: string;
  customerAddress?: string;
  currentPlan?: string;
  errorMessage?: string;
}

export interface PurchaseResponse {
  success: boolean;
  transactionRef?: string;
  providerRef?: string;
  status: 'completed' | 'pending' | 'failed' | 'processing';
  message?: string;
  errorMessage?: string;
  token?: string; // For electricity
  units?: string; // For electricity
  data?: any; // Additional provider-specific data
}

export interface DataPlan {
  planId: string;
  name: string;
  amount: number;
  validity: string;
  dataAmount: string;
}

export interface CablePlan {
  packageId: string;
  name: string;
  amount: number;
  validity: string;
}

/**
 * Bill Payment Provider Interface
 * All providers (VTPass, Clubkonnect, VTU.ng) must implement this interface
 */
export interface IBillPaymentProvider {
  /**
   * Provider identification
   */
  readonly providerName: string;
  readonly providerType: 'vtpass' | 'clubkonnect' | 'vtung';

  /**
   * Initialize provider with credentials
   */
  initialize(credentials: ApiCredentials): void;

  /**
   * Airtime Purchase
   */
  purchaseAirtime(request: AirtimeRequest): Promise<PurchaseResponse>;

  /**
   * Data Purchase
   */
  purchaseData(request: DataRequest): Promise<PurchaseResponse>;

  /**
   * Cable TV Purchase
   */
  purchaseCableTV(request: CableRequest): Promise<PurchaseResponse>;

  /**
   * Electricity Purchase
   */
  purchaseElectricity(request: ElectricityRequest): Promise<PurchaseResponse>;

  /**
   * Betting Wallet Funding
   */
  fundBettingWallet(request: BettingRequest): Promise<PurchaseResponse>;

  /**
   * Validate Customer (Electricity Meter or Cable Smartcard)
   */
  validateCustomer(request: ValidationRequest): Promise<ValidationResponse>;

  /**
   * Fetch Data Plans
   */
  fetchDataPlans(network: string): Promise<DataPlan[]>;

  /**
   * Fetch Cable TV Plans
   */
  fetchCablePlans(provider: string): Promise<CablePlan[]>;

  /**
   * Verify Transaction Status
   */
  verifyTransaction(transactionRef: string): Promise<PurchaseResponse>;
}
