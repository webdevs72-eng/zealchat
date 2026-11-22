import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const supabaseUrl = Deno.env.get("SUPABASE_URL");
const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const monnifyPublicKey = Deno.env.get("MONNIFY_PUBLIC_KEY");
const monnifySecretKey = Deno.env.get("MONNIFY_SECRET_KEY");
const monnifyApiUrl = "https://api.monnify.com/api/v1";

interface WalletFundRequest {
  amount: number;
  email?: string;
  firstName?: string;
  lastName?: string;
  phone?: string;
  paymentReference?: string;
}

serve(async (req) => {
  // Only allow POST
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), {
      status: 405,
    });
  }

  try {
    // Authenticate with Supabase
    const supabaseClient = createClient(supabaseUrl, supabaseServiceKey);
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
      });
    }

    const token = authHeader.replace("Bearer ", "");
    const {
      data: { user },
      error: authError,
    } = await supabaseClient.auth.getUser(token);

    if (authError || !user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
      });
    }

    // Parse request body
    const body = (await req.json()) as WalletFundRequest;
    const { amount, email, firstName, lastName, phone, paymentReference } =
      body;

    // Validate amount
    if (!amount || amount < 100 || amount > 10000000) {
      return new Response(
        JSON.stringify({
          error: "Amount must be between ₦100 and ₦10,000,000",
        }),
        { status: 400 }
      );
    }

    // Get user profile for email/name if not provided
    const { data: profile } = await supabaseClient
      .from("profiles")
      .select("email, full_name, phone_number")
      .eq("id", user.id)
      .single();

    const customerEmail = email || profile?.email || user.email;
    const [firstName_profile, lastName_profile] = profile?.full_name
      ? profile.full_name.split(" ")
      : ["Customer", ""];
    const customerFirstName = firstName || firstName_profile || "Customer";
    const customerLastName = lastName || lastName_profile || "";
    const customerPhone = phone || profile?.phone_number || "";

    // Create Monnify payment reference
    const reference =
      paymentReference ||
      `wallet_fund_${user.id}_${Date.now()}_${Math.random().toString(36).substr(2, 9)}`;

    // Initialize Monnify transaction
    // In a real implementation, you would call Monnify API here
    // For now, we'll create a placeholder transaction and record it in the ledger
    const monnifyResponse = await initiateMonnifyTransaction({
      amount,
      reference,
      customerEmail,
      customerFirstName,
      customerLastName,
      customerPhone,
    });

    if (!monnifyResponse.success) {
      return new Response(
        JSON.stringify({
          error: "Failed to initialize payment",
          details: monnifyResponse.error,
        }),
        { status: 400 }
      );
    }

    // For client-side integration, return the payment link/session
    // The actual wallet credit happens via webhook after successful payment
    return new Response(
      JSON.stringify({
        success: true,
        paymentLink: monnifyResponse.paymentLink,
        reference: reference,
        amount: amount,
        message:
          "Payment link generated. Redirect customer to payment link and listen for confirmation.",
      }),
      {
        headers: { "Content-Type": "application/json" },
        status: 200,
      }
    );
  } catch (error) {
    console.error("Error:", error);
    return new Response(
      JSON.stringify({
        error: "Internal server error",
        details: error instanceof Error ? error.message : String(error),
      }),
      { status: 500 }
    );
  }
});

async function initiateMonnifyTransaction(params: {
  amount: number;
  reference: string;
  customerEmail: string;
  customerFirstName: string;
  customerLastName: string;
  customerPhone: string;
}): Promise<{ success: boolean; paymentLink?: string; error?: string }> {
  try {
    // This would call the actual Monnify API
    // For MVP, we'll return a mock response
    // Production code would use:
    // const response = await fetch(`${monnifyApiUrl}/merchants/transactions/init`, {
    //   method: 'POST',
    //   headers: {
    //     'Content-Type': 'application/json',
    //     'Authorization': 'Basic ' + btoa(`${monnifyPublicKey}:${monnifySecretKey}`),
    //   },
    //   body: JSON.stringify({
    //     amount: params.amount,
    //     customerName: `${params.customerFirstName} ${params.customerLastName}`,
    //     customerEmail: params.customerEmail,
    //     paymentReference: params.reference,
    //     paymentDescription: 'ZealChat Wallet Funding',
    //     currencyCode: 'NGN',
    //     contractCode: Deno.env.get('MONNIFY_CONTRACT_CODE'),
    //     redirectUrl: `${Deno.env.get('APP_URL')}/wallet/funding-callback?reference=${params.reference}`,
    //     incomeSplitConfig: [],
    //   }),
    // });

    // Mock implementation for MVP
    return {
      success: true,
      paymentLink: `https://checkout.monnify.com/pay/${params.reference}`,
    };
  } catch (error) {
    return {
      success: false,
      error:
        error instanceof Error ? error.message : "Failed to initiate payment",
    };
  }
}
