/**
 * Clubkonnect Provider Implementation
 * 
 * Implements IBillPaymentProvider interface for Clubkonnect API
 * API Documentation: https://www.clubkonnect.com/documentation
 */

import axios, { AxiosInstance } from 'axios';
import {
  IBillPaymentProvider,
  ApiCredentials,
  AirtimeRequest,
  DataRequest,
  CableRequest,
  ElectricityRequest,
  BettingRequest,
  ValidationRequest,
  ValidationResponse,
  PurchaseResponse,
  DataPlan,
  CablePlan,
} from './IBillPaymentProvider';

export class ClubkonnectProvider implements IBillPaymentProvider {
  public readonly providerName = 'Clubkonnect';
  public readonly providerType = 'clubkonnect' as const;

  private apiKey: string = '';
  private secretKey: string = '';
  private baseUrl: string = '';
  private httpClient: AxiosInstance | null = null;

  initialize(credentials: ApiCredentials): void {
    this.apiKey = credentials.apiKey;
    this.secretKey = credentials.secretKey || '';
    this.baseUrl = credentials.baseUrl;

    // Create HTTP client with authentication
    this.httpClient = axios.create({
      baseURL: this.baseUrl,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${this.apiKey}`,
      },
      timeout: 30000,
    });

    console.log(`✅ Clubkonnect provider initialized with base URL: ${this.baseUrl}`);
  }

  /**
   * Map network names to Clubkonnect network codes
   */
  private mapNetworkToCode(network: string): number {
    const mapping: Record<string, number> = {
      'mtn': 1,
      'glo': 2,
      'airtel': 3,
      '9mobile': 4,
      'etisalat': 4,
    };
    return mapping[network.toLowerCase()] || 1;
  }

  /**
   * Map disco names to Clubkonnect disco codes
   */
  private mapDiscoToCode(disco: string): number {
    const mapping: Record<string, number> = {
      'ikedc': 1,
      'ekedc': 2,
      'aedc': 3,
      'phedc': 4,
      'kaedc': 5,
      'kedc': 6,
      'ibedc': 7,
      'jedc': 8,
    };
    return mapping[disco.toLowerCase()] || 1;
  }

  async purchaseAirtime(request: AirtimeRequest): Promise<PurchaseResponse> {
    if (!this.httpClient) {
      throw new Error('Clubkonnect provider not initialized');
    }

    try {
      console.log(`📞 Clubkonnect: Purchasing airtime - ${request.network} ₦${request.amount}`);

      const networkCode = this.mapNetworkToCode(request.network);
      const response = await this.httpClient.post('/airtime', {
        UserID: this.apiKey,
        RequestID: request.requestId,
        Network: networkCode,
        MobileNumber: request.phone,
        Amount: request.amount,
      });

      const data = response.data;

      // Clubkonnect response structure:
      // { status: "success", message: "...", orderid: "...", ...}
      if (data.status === 'success' || data.status?.toLowerCase() === 'successful') {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.orderid || data.orderId,
          message: data.message || 'Transaction successful',
          data: data,
        };
      } else if (data.status === 'pending') {
        return {
          success: false,
          status: 'pending',
          transactionRef: request.requestId,
          providerRef: data.orderid,
          message: data.message,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.message || 'Transaction failed',
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ Clubkonnect airtime purchase error:', error);
      return {
        success: false,
        status: 'failed',
        transactionRef: request.requestId,
        errorMessage: error.response?.data?.message || error.message,
      };
    }
  }

  async purchaseData(request: DataRequest): Promise<PurchaseResponse> {
    if (!this.httpClient) {
      throw new Error('Clubkonnect provider not initialized');
    }

    try {
      console.log(`📞 Clubkonnect: Purchasing data - ${request.network} ${request.planId}`);

      const networkCode = this.mapNetworkToCode(request.network);
      const response = await this.httpClient.post('/data', {
        UserID: this.apiKey,
        RequestID: request.requestId,
        Network: networkCode,
        MobileNumber: request.phone,
        DataPlan: request.planId,
        Amount: request.amount,
      });

      const data = response.data;

      if (data.status === 'success') {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.orderid,
          message: data.message,
          data: data,
        };
      } else if (data.status === 'pending') {
        return {
          success: false,
          status: 'pending',
          transactionRef: request.requestId,
          providerRef: data.orderid,
          message: data.message,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.message,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ Clubkonnect data purchase error:', error);
      return {
        success: false,
        status: 'failed',
        transactionRef: request.requestId,
        errorMessage: error.response?.data?.message || error.message,
      };
    }
  }

  async purchaseCableTV(request: CableRequest): Promise<PurchaseResponse> {
    if (!this.httpClient) {
      throw new Error('Clubkonnect provider not initialized');
    }

    try {
      console.log(`📞 Clubkonnect: Purchasing cable TV - ${request.provider}`);

      const response = await this.httpClient.post('/cable', {
        UserID: this.apiKey,
        RequestID: request.requestId,
        CableProvider: request.provider.toUpperCase(),
        SmartCardNumber: request.smartcard,
        Package: request.packageId,
        Amount: request.amount,
      });

      const data = response.data;

      if (data.status === 'success') {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.orderid,
          message: data.message,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.message,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ Clubkonnect cable TV purchase error:', error);
      return {
        success: false,
        status: 'failed',
        transactionRef: request.requestId,
        errorMessage: error.response?.data?.message || error.message,
      };
    }
  }

  async purchaseElectricity(request: ElectricityRequest): Promise<PurchaseResponse> {
    if (!this.httpClient) {
      throw new Error('Clubkonnect provider not initialized');
    }

    try {
      console.log(`📞 Clubkonnect: Purchasing electricity - ${request.disco}`);

      const discoCode = this.mapDiscoToCode(request.disco);
      const response = await this.httpClient.post('/electricity', {
        UserID: this.apiKey,
        RequestID: request.requestId,
        Disco: discoCode,
        MeterNumber: request.meterNumber,
        MeterType: request.meterType,
        Amount: request.amount,
      });

      const data = response.data;

      if (data.status === 'success') {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.orderid,
          token: data.token,
          units: data.units,
          message: data.message,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.message,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ Clubkonnect electricity purchase error:', error);
      return {
        success: false,
        status: 'failed',
        transactionRef: request.requestId,
        errorMessage: error.response?.data?.message || error.message,
      };
    }
  }

  async fundBettingWallet(request: BettingRequest): Promise<PurchaseResponse> {
    if (!this.httpClient) {
      throw new Error('Clubkonnect provider not initialized');
    }

    try {
      console.log(`📞 Clubkonnect: Funding betting wallet - ${request.provider}`);

      const response = await this.httpClient.post('/betting', {
        UserID: this.apiKey,
        RequestID: request.requestId,
        Provider: request.provider.toUpperCase(),
        CustomerID: request.customerId,
        Amount: request.amount,
      });

      const data = response.data;

      if (data.status === 'success') {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.orderid,
          message: data.message,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.message,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ Clubkonnect betting funding error:', error);
      return {
        success: false,
        status: 'failed',
        transactionRef: request.requestId,
        errorMessage: error.response?.data?.message || error.message,
      };
    }
  }

  async validateCustomer(request: ValidationRequest): Promise<ValidationResponse> {
    if (!this.httpClient) {
      throw new Error('Clubkonnect provider not initialized');
    }

    try {
      console.log(`📞 Clubkonnect: Validating customer - ${request.serviceType}`);

      const response = await this.httpClient.post('/verify', {
        UserID: this.apiKey,
        Type: request.serviceType,
        Number: request.identifier,
      });

      const data = response.data;

      if (data.status === 'success' && data.customer) {
        return {
          isValid: true,
          customerName: data.customer.name || data.customer.customerName,
          customerAddress: data.customer.address,
          currentPlan: data.customer.currentPlan || data.customer.package,
        };
      } else {
        return {
          isValid: false,
          errorMessage: data.message || 'Validation failed',
        };
      }
    } catch (error: any) {
      console.error('❌ Clubkonnect validation error:', error);
      return {
        isValid: false,
        errorMessage: error.response?.data?.message || error.message,
      };
    }
  }

  async fetchDataPlans(network: string): Promise<DataPlan[]> {
    if (!this.httpClient) {
      throw new Error('Clubkonnect provider not initialized');
    }

    try {
      console.log(`📞 Clubkonnect: Fetching data plans for ${network}`);

      const networkCode = this.mapNetworkToCode(network);
      const response = await this.httpClient.get(`/data-plans?network=${networkCode}`);

      const data = response.data;

      if (data.status === 'success' && data.plans) {
        return data.plans.map((plan: any) => ({
          planId: plan.planId || plan.id,
          name: plan.name || plan.planName,
          amount: parseFloat(plan.amount || plan.price),
          validity: plan.validity || plan.duration || '30 days',
          dataAmount: plan.dataAmount || plan.size,
        }));
      }

      return [];
    } catch (error: any) {
      console.error('❌ Clubkonnect fetch data plans error:', error);
      return [];
    }
  }

  async fetchCablePlans(provider: string): Promise<CablePlan[]> {
    if (!this.httpClient) {
      throw new Error('Clubkonnect provider not initialized');
    }

    try {
      console.log(`📞 Clubkonnect: Fetching cable plans for ${provider}`);

      const response = await this.httpClient.get(`/cable-plans?provider=${provider.toUpperCase()}`);

      const data = response.data;

      if (data.status === 'success' && data.packages) {
        return data.packages.map((plan: any) => ({
          packageId: plan.packageId || plan.id,
          name: plan.name || plan.packageName,
          amount: parseFloat(plan.amount || plan.price),
          validity: plan.validity || '30 days',
        }));
      }

      return [];
    } catch (error: any) {
      console.error('❌ Clubkonnect fetch cable plans error:', error);
      return [];
    }
  }

  async verifyTransaction(transactionRef: string): Promise<PurchaseResponse> {
    if (!this.httpClient) {
      throw new Error('Clubkonnect provider not initialized');
    }

    try {
      console.log(`📞 Clubkonnect: Verifying transaction ${transactionRef}`);

      const response = await this.httpClient.post('/verify-transaction', {
        UserID: this.apiKey,
        RequestID: transactionRef,
      });

      const data = response.data;

      if (data.status === 'success') {
        return {
          success: true,
          status: 'completed',
          transactionRef: transactionRef,
          providerRef: data.orderid,
          message: data.message,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: transactionRef,
          errorMessage: data.message,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ Clubkonnect verify transaction error:', error);
      return {
        success: false,
        status: 'failed',
        transactionRef: transactionRef,
        errorMessage: error.response?.data?.message || error.message,
      };
    }
  }
}
