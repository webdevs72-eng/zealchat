/**
 * VTPass Provider Implementation
 * 
 * Implements IBillPaymentProvider interface for VTPass API
 * API Documentation: https://www.vtpass.com/documentation/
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

export class VTPassProvider implements IBillPaymentProvider {
  public readonly providerName = 'VTPass';
  public readonly providerType = 'vtpass' as const;

  private apiKey: string = '';
  private publicKey: string = '';
  private secretKey: string = '';
  private baseUrl: string = '';
  private httpClient: AxiosInstance | null = null;

  initialize(credentials: ApiCredentials): void {
    this.apiKey = credentials.apiKey;
    this.publicKey = credentials.publicKey || '';
    this.secretKey = credentials.secretKey || '';
    this.baseUrl = credentials.baseUrl;

    // Create HTTP client with authentication
    this.httpClient = axios.create({
      baseURL: this.baseUrl,
      headers: {
        'Content-Type': 'application/json',
        'api-key': this.apiKey,
        'public-key': this.publicKey,
      },
      timeout: 30000,
    });

    console.log(`✅ VTPass provider initialized with base URL: ${this.baseUrl}`);
  }

  /**
   * Map network names to VTPass service IDs
   */
  private mapNetworkToServiceId(network: string): string {
    const mapping: Record<string, string> = {
      'mtn': 'mtn',
      'airtel': 'airtel',
      'glo': 'glo',
      '9mobile': 'etisalat',
      'etisalat': 'etisalat',
    };
    return mapping[network.toLowerCase()] || network.toLowerCase();
  }

  /**
   * Map disco names to VTPass service IDs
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

  async purchaseAirtime(request: AirtimeRequest): Promise<PurchaseResponse> {
    if (!this.httpClient) {
      throw new Error('VTPass provider not initialized');
    }

    try {
      console.log(`📞 VTPass: Purchasing airtime - ${request.network} ₦${request.amount}`);

      const serviceId = this.mapNetworkToServiceId(request.network);
      const response = await this.httpClient.post('/pay', {
        request_id: request.requestId,
        serviceID: serviceId,
        amount: request.amount,
        phone: request.phone,
      });

      const data = response.data;

      // VTPass response structure:
      // { code: "000", response_description: "TRANSACTION SUCCESSFUL", ...}
      if (data.code === '000' || data.response_description?.includes('SUCCESSFUL')) {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.requestId || data.transactionId,
          message: data.response_description || 'Transaction successful',
          data: data,
        };
      } else if (data.code === '099' || data.response_description?.includes('PENDING')) {
        return {
          success: false,
          status: 'pending',
          transactionRef: request.requestId,
          providerRef: data.requestId,
          message: data.response_description,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.response_description || 'Transaction failed',
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ VTPass airtime purchase error:', error);
      return {
        success: false,
        status: 'failed',
        transactionRef: request.requestId,
        errorMessage: error.response?.data?.response_description || error.message,
      };
    }
  }

  async purchaseData(request: DataRequest): Promise<PurchaseResponse> {
    if (!this.httpClient) {
      throw new Error('VTPass provider not initialized');
    }

    try {
      console.log(`📞 VTPass: Purchasing data - ${request.network} ${request.planId}`);

      const response = await this.httpClient.post('/pay', {
        request_id: request.requestId,
        serviceID: request.planId, // VTPass uses plan ID as service ID
        billersCode: request.phone,
        variation_code: request.planId,
        amount: request.amount,
        phone: request.phone,
      });

      const data = response.data;

      if (data.code === '000') {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.requestId,
          message: data.response_description,
          data: data,
        };
      } else if (data.code === '099') {
        return {
          success: false,
          status: 'pending',
          transactionRef: request.requestId,
          providerRef: data.requestId,
          message: data.response_description,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.response_description,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ VTPass data purchase error:', error);
      return {
        success: false,
        status: 'failed',
        transactionRef: request.requestId,
        errorMessage: error.response?.data?.response_description || error.message,
      };
    }
  }

  async purchaseCableTV(request: CableRequest): Promise<PurchaseResponse> {
    if (!this.httpClient) {
      throw new Error('VTPass provider not initialized');
    }

    try {
      console.log(`📞 VTPass: Purchasing cable TV - ${request.provider}`);

      const serviceId = request.provider.toLowerCase();
      const response = await this.httpClient.post('/pay', {
        request_id: request.requestId,
        serviceID: serviceId,
        billersCode: request.smartcard,
        variation_code: request.packageId,
        amount: request.amount,
        phone: '', // Optional for cable
      });

      const data = response.data;

      if (data.code === '000') {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.requestId,
          message: data.response_description,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.response_description,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ VTPass cable TV purchase error:', error);
      return {
        success: false,
        status: 'failed',
        transactionRef: request.requestId,
        errorMessage: error.response?.data?.response_description || error.message,
      };
    }
  }

  async purchaseElectricity(request: ElectricityRequest): Promise<PurchaseResponse> {
    if (!this.httpClient) {
      throw new Error('VTPass provider not initialized');
    }

    try {
      console.log(`📞 VTPass: Purchasing electricity - ${request.disco}`);

      const serviceId = this.mapDiscoToServiceId(request.disco);
      const response = await this.httpClient.post('/pay', {
        request_id: request.requestId,
        serviceID: serviceId,
        billersCode: request.meterNumber,
        variation_code: request.meterType,
        amount: request.amount,
        phone: '',
      });

      const data = response.data;

      if (data.code === '000') {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.requestId,
          token: data.token || data.purchased_code,
          units: data.units,
          message: data.response_description,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.response_description,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ VTPass electricity purchase error:', error);
      return {
        success: false,
        status: 'failed',
        transactionRef: request.requestId,
        errorMessage: error.response?.data?.response_description || error.message,
      };
    }
  }

  async fundBettingWallet(request: BettingRequest): Promise<PurchaseResponse> {
    if (!this.httpClient) {
      throw new Error('VTPass provider not initialized');
    }

    try {
      console.log(`📞 VTPass: Funding betting wallet - ${request.provider}`);

      const serviceId = request.provider.toLowerCase();
      const response = await this.httpClient.post('/pay', {
        request_id: request.requestId,
        serviceID: serviceId,
        billersCode: request.customerId,
        amount: request.amount,
      });

      const data = response.data;

      if (data.code === '000') {
        return {
          success: true,
          status: 'completed',
          transactionRef: request.requestId,
          providerRef: data.requestId,
          message: data.response_description,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: request.requestId,
          errorMessage: data.response_description,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ VTPass betting funding error:', error);
      return {
        success: false,
        status: 'failed',
        transactionRef: request.requestId,
        errorMessage: error.response?.data?.response_description || error.message,
      };
    }
  }

  async validateCustomer(request: ValidationRequest): Promise<ValidationResponse> {
    if (!this.httpClient) {
      throw new Error('VTPass provider not initialized');
    }

    try {
      console.log(`📞 VTPass: Validating customer - ${request.serviceType}`);

      const response = await this.httpClient.post('/merchant-verify', {
        billersCode: request.identifier,
        serviceID: request.serviceType,
      });

      const data = response.data;

      if (data.code === '000' && data.content) {
        return {
          isValid: true,
          customerName: data.content.Customer_Name,
          customerAddress: data.content.Address,
          currentPlan: data.content.Current_Bouquet,
        };
      } else {
        return {
          isValid: false,
          errorMessage: data.response_description || 'Validation failed',
        };
      }
    } catch (error: any) {
      console.error('❌ VTPass validation error:', error);
      return {
        isValid: false,
        errorMessage: error.response?.data?.response_description || error.message,
      };
    }
  }

  async fetchDataPlans(network: string): Promise<DataPlan[]> {
    if (!this.httpClient) {
      throw new Error('VTPass provider not initialized');
    }

    try {
      console.log(`📞 VTPass: Fetching data plans for ${network}`);

      const serviceId = this.mapNetworkToServiceId(network);
      const response = await this.httpClient.get(`/service-variations?serviceID=${serviceId}-data`);

      const data = response.data;

      if (data.code === '000' && data.content?.variations) {
        return data.content.variations.map((plan: any) => ({
          planId: plan.variation_code,
          name: plan.name,
          amount: parseFloat(plan.variation_amount),
          validity: plan.fixedPrice === 'Yes' ? plan.name : '30 days',
          dataAmount: plan.name,
        }));
      }

      return [];
    } catch (error: any) {
      console.error('❌ VTPass fetch data plans error:', error);
      return [];
    }
  }

  async fetchCablePlans(provider: string): Promise<CablePlan[]> {
    if (!this.httpClient) {
      throw new Error('VTPass provider not initialized');
    }

    try {
      console.log(`📞 VTPass: Fetching cable plans for ${provider}`);

      const serviceId = provider.toLowerCase();
      const response = await this.httpClient.get(`/service-variations?serviceID=${serviceId}`);

      const data = response.data;

      if (data.code === '000' && data.content?.variations) {
        return data.content.variations.map((plan: any) => ({
          packageId: plan.variation_code,
          name: plan.name,
          amount: parseFloat(plan.variation_amount),
          validity: '30 days',
        }));
      }

      return [];
    } catch (error: any) {
      console.error('❌ VTPass fetch cable plans error:', error);
      return [];
    }
  }

  async verifyTransaction(transactionRef: string): Promise<PurchaseResponse> {
    if (!this.httpClient) {
      throw new Error('VTPass provider not initialized');
    }

    try {
      console.log(`📞 VTPass: Verifying transaction ${transactionRef}`);

      const response = await this.httpClient.post('/requery', {
        request_id: transactionRef,
      });

      const data = response.data;

      if (data.code === '000') {
        return {
          success: true,
          status: 'completed',
          transactionRef: transactionRef,
          providerRef: data.requestId,
          message: data.response_description,
          data: data,
        };
      } else {
        return {
          success: false,
          status: 'failed',
          transactionRef: transactionRef,
          errorMessage: data.response_description,
          data: data,
        };
      }
    } catch (error: any) {
      console.error('❌ VTPass verify transaction error:', error);
      return {
        success: false,
        status: 'failed',
        transactionRef: transactionRef,
        errorMessage: error.response?.data?.response_description || error.message,
      };
    }
  }
}
