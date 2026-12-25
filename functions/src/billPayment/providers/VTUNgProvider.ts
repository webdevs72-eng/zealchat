/**
 * VTU.ng Provider Implementation
 * 
 * Implements IBillPaymentProvider interface for VTU.ng API
 * API Documentation: https://vtu.ng/documentation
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

export class VTUNgProvider implements IBillPaymentProvider {
  public readonly providerName = 'VTU.ng';
  public readonly providerType = 'vtung' as const;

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
        'api-key': this.apiKey,
        'secret-key': this.secretKey,
      },
      timeout: 30000,
    });

    console.log(`✅ VTU.ng provider initialized with base URL: ${this.baseUrl}`);
  }

  /**
   * Map network names to VTU.ng service IDs
   */
  private mapNetworkToServiceId(network: string): string {
    const mapping: Record<string, string> = {
      'mtn': 'mtn',
      'airtel': 'airtel',
      'glo': 'glo',
      '9mobile': '9mobile',
      'etisalat': '9mobile',
    };
    return mapping[network.toLowerCase()] || network.toLowerCase();
  }

  /**
   * Map disco names to VTU.ng service IDs
   */
  private mapDiscoToServiceId(disco: string): string {
    const mapping: Record<string, string> = {
      'ikedc': 'ikeja-electric',
      'ekedc': 'eko-electric',
      'aedc': 'abuja-electric',
      'phedc': 'portharcourt-electric',
      'kaedc': 'kaduna-electric',
      'kedc': 'kano-electric',
      'ibedc': 'ibadan-electric',
      'jedc': 'jos-electric',
    };
    return mapping[disco.toLowerCase()] || disco.toLowerCase();
  }

  /**
   * Check if response indicates success
   */
  private isSuccess(data: any): boolean {
    // VTU.ng success indicators
    const code = data.code?.toString().toLowerCase();
    const status = data.status?.toLowerCase();
    const message = data.message?.toLowerCase() || '';

    return (
      code === '000' ||
      code === '100' ||
      status === 'success' ||
      status === 'successful' ||
      status === 'completed' ||
      message.includes('success') ||
      message.includes('delivered')
    );
  }

  /**
   * Check if response indicates pending
   */
  private isPending(data: any): boolean {
    const code = data.code?.toString().toLowerCase();
    const status = data.status?.toLowerCase();

    return (
      code === '099' ||
      status === 'pending' ||
      status === 'processing'
    );
  }

  async purchaseAirtime(request: AirtimeRequest): Promise<PurchaseResponse> {
    if (!this.httpClient) {
      throw new Error('VTU.ng provider not initialized');
    }

    try {
      console.log(`📞 VTU.ng: Purchasing airtime - ${request.network} ₦${request.amount}`);

      const serviceId = this.mapNetworkToServiceId(request.network);
      const response = await this.httpClient.post('/airtime', {
        request_id: request.requestId,
        service_id: serviceId,
        amount: request.amount,
        phone: request.phone,
      });

      const data = response.data;

      if (this.isSuccess(data)) {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.order_id || data.transaction_id,
          message: data.message || 'Transaction successful',
          data: data,
        };
      } else if (this.isPending(data)) {
        return {
          success: false,
          status: 'pending',
          transactionRef: request.requestId,
          providerRef: data.order_id,
          message: data.message,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.message || data.error || 'Transaction failed',
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ VTU.ng airtime purchase error:', error);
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
      throw new Error('VTU.ng provider not initialized');
    }

    try {
      console.log(`📞 VTU.ng: Purchasing data - ${request.network} ${request.planId}`);

      const response = await this.httpClient.post('/data', {
        request_id: request.requestId,
        service_id: request.planId,
        phone: request.phone,
        amount: request.amount,
      });

      const data = response.data;

      if (this.isSuccess(data)) {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.order_id,
          message: data.message,
          data: data,
        };
      } else if (this.isPending(data)) {
        return {
          success: false,
          status: 'pending',
          transactionRef: request.requestId,
          providerRef: data.order_id,
          message: data.message,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.message || data.error,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ VTU.ng data purchase error:', error);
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
      throw new Error('VTU.ng provider not initialized');
    }

    try {
      console.log(`📞 VTU.ng: Purchasing cable TV - ${request.provider}`);

      const response = await this.httpClient.post('/tv', {
        request_id: request.requestId,
        service_id: request.provider.toLowerCase(),
        smartcard_number: request.smartcard,
        variation_code: request.packageId,
        amount: request.amount,
      });

      const data = response.data;

      if (this.isSuccess(data)) {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.order_id,
          message: data.message,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.message || data.error,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ VTU.ng cable TV purchase error:', error);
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
      throw new Error('VTU.ng provider not initialized');
    }

    try {
      console.log(`📞 VTU.ng: Purchasing electricity - ${request.disco}`);

      const serviceId = this.mapDiscoToServiceId(request.disco);
      const response = await this.httpClient.post('/electricity', {
        request_id: request.requestId,
        service_id: serviceId,
        meter_number: request.meterNumber,
        meter_type: request.meterType,
        amount: request.amount,
      });

      const data = response.data;

      if (this.isSuccess(data)) {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.order_id,
          token: data.token || data.purchased_code,
          units: data.units || data.unit,
          message: data.message,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.message || data.error,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ VTU.ng electricity purchase error:', error);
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
      throw new Error('VTU.ng provider not initialized');
    }

    try {
      console.log(`📞 VTU.ng: Funding betting wallet - ${request.provider}`);

      const response = await this.httpClient.post('/betting', {
        request_id: request.requestId,
        service_id: request.provider.toLowerCase(),
        customer_id: request.customerId,
        amount: request.amount,
      });

      const data = response.data;

      if (this.isSuccess(data)) {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.order_id,
          message: data.message,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.message || data.error,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ VTU.ng betting funding error:', error);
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
      throw new Error('VTU.ng provider not initialized');
    }

    try {
      console.log(`📞 VTU.ng: Validating customer - ${request.serviceType}`);

      const response = await this.httpClient.post('/verify-customer', {
        service_id: request.serviceType,
        billersCode: request.identifier,
      });

      const data = response.data;

      if (this.isSuccess(data) && data.customer) {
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
      console.error('❌ VTU.ng validation error:', error);
      return {
        isValid: false,
        errorMessage: error.response?.data?.message || error.message,
      };
    }
  }

  async fetchDataPlans(network: string): Promise<DataPlan[]> {
    if (!this.httpClient) {
      throw new Error('VTU.ng provider not initialized');
    }

    try {
      console.log(`📞 VTU.ng: Fetching data plans for ${network}`);

      const serviceId = this.mapNetworkToServiceId(network);
      const response = await this.httpClient.get(`/data-plans/${serviceId}`);

      const data = response.data;

      if (data.plans) {
        return data.plans.map((plan: any) => ({
          planId: plan.plan_id || plan.service_id,
          name: plan.name || plan.plan_name,
          amount: parseFloat(plan.amount || plan.price),
          validity: plan.validity || plan.duration || '30 days',
          dataAmount: plan.data_amount || plan.size,
        }));
      }

      return [];
    } catch (error: any) {
      console.error('❌ VTU.ng fetch data plans error:', error);
      return [];
    }
  }

  async fetchCablePlans(provider: string): Promise<CablePlan[]> {
    if (!this.httpClient) {
      throw new Error('VTU.ng provider not initialized');
    }

    try {
      console.log(`📞 VTU.ng: Fetching cable plans for ${provider}`);

      const response = await this.httpClient.get(`/tv-packages/${provider.toLowerCase()}`);

      const data = response.data;

      if (data.packages) {
        return data.packages.map((plan: any) => ({
          packageId: plan.variation_code || plan.package_id,
          name: plan.name || plan.package_name,
          amount: parseFloat(plan.amount || plan.price),
          validity: plan.validity || '30 days',
        }));
      }

      return [];
    } catch (error: any) {
      console.error('❌ VTU.ng fetch cable plans error:', error);
      return [];
    }
  }

  async verifyTransaction(transactionRef: string): Promise<PurchaseResponse> {
    if (!this.httpClient) {
      throw new Error('VTU.ng provider not initialized');
    }

    try {
      console.log(`📞 VTU.ng: Verifying transaction ${transactionRef}`);

      const response = await this.httpClient.post('/verify-transaction', {
        request_id: transactionRef,
      });

      const data = response.data;

      if (this.isSuccess(data)) {
        return {
          success: true,
          status: 'completed',
          transactionRef: transactionRef,
          providerRef: data.order_id,
          message: data.message,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: transactionRef,
          errorMessage: data.message || data.error,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ VTU.ng verify transaction error:', error);
      return {
        success: false,
        status: 'failed',
        transactionRef: transactionRef,
        errorMessage: error.response?.data?.message || error.message,
      };
    }
  }
}
