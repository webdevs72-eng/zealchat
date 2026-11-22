import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { createHmac } from "https://deno.land/std@0.208.0/crypto/mod.ts";

const supabaseUrl = Deno.env.get("SUPABASE_URL");
const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const monnifyWebhookSecret = Deno.env.get("MONNIFY_WEBHOOK_SECRET");

serve(async (req) => {
  // Only allow POST
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), {
      status: 405,
    });
  }

  try {
    // Verify webhook signature
    const signature = req.headers.get("Monnify-Signature");
    if (!signature || !monnifyWebhookSecret) {
      console.warn("Missing signature or webhook secret");
      return new Response(
        JSON.stringify({ error: "Invalid webhook" }),
        { status: 401 }
      );
    }

    const body = await req.text();
    const expectedSignature = calculateSignature(body, monnifyWebhookSecret);

    if (signature !== expectedSignature) {
      console.warn("Signature mismatch");
      return new Response(
        JSON.stringify({ error: "Invalid signature" }),
        { status: 401 }
      );
    }

    const payload = JSON.parse(body);
    console.log("Webhook payload:", payload);

    // Check for successful payment
    if (payload.eventType !== "SUCCESSFUL_TRANSACTION") {
      console.log("Ignoring non-successful event:", payload.eventType);
      return new Response(JSON.stringify({ success: true }), { status: 200 });
    }

    const supabaseClient = createClient(supabaseUrl, supabaseServiceKey);

    // Extract payment details
    const reference = payload.transactionReference;
    const amount = payload.amountPaid || payload.amount;
    const monnifyRef = payload.transactionReference;

    // Extract userId from payment reference (format: wallet_fund_${userId}_${timestamp}_${rand})
    const parts = reference.split("_");
    if (parts[0] !== "wallet" || parts[1] !== "fund") {
      console.warn("Invalid reference format:", reference);
      return new Response(JSON.stringify({ success: true }), { status: 200 });
    }

    const userId = parts[2];
    if (!userId) {
      console.warn("Could not extract userId from reference");
      return new Response(JSON.stringify({ success: true }), { status: 200 });
    }

    // Get wallet
    const { data: wallet, error: walletError } = await supabaseClient
      .from("wallets")
      .select("id, balance")
      .eq("user_id", userId)
      .single();

    if (walletError || !wallet) {
      console.error("Wallet not found:", walletError);
      return new Response(
        JSON.stringify({ error: "Wallet not found" }),
        { status: 400 }
      );
    }

    // Begin transaction: credit wallet + create ledger entry
    const newBalance = (wallet.balance || 0) + amount;

    // Update wallet balance
    const { error: updateError } = await supabaseClient
      .from("wallets")
      .update({ balance: newBalance })
      .eq("id", wallet.id);

    if (updateError) {
      console.error("Failed to update wallet:", updateError);
      return new Response(
        JSON.stringify({ error: "Failed to update wallet" }),
        { status: 500 }
      );
    }

    // Create ledger entry
    const { error: ledgerError } = await supabaseClient
      .from("wallet_ledger")
      .insert({
        wallet_id: wallet.id,
        user_id: userId,
        entry_type: "walletFunding",
        amount: amount,
        balance_after: newBalance,
        reference: monnifyRef,
        description: `Wallet funded via Monnify - ₦${amount}`,
        status: "completed",
        metadata: {
          monnify_reference: monnifyRef,
          payment_method: "monnify",
          webhook_event: payload.eventType,
        },
      });

    if (ledgerError) {
      console.error("Failed to create ledger entry:", ledgerError);
      // Wallet was credited but ledger entry failed - this is a data integrity issue
      // In production, you'd want to handle this more carefully (e.g., reverse the wallet credit)
      return new Response(
        JSON.stringify({ error: "Failed to record transaction" }),
        { status: 500 }
      );
    }

    console.log("Successfully processed payment:", {
      userId,
      amount,
      reference,
      newBalance,
    });

    return new Response(JSON.stringify({ success: true }), { status: 200 });
  } catch (error) {
    console.error("Webhook error:", error);
    return new Response(
      JSON.stringify({
        error: "Internal server error",
        details: error instanceof Error ? error.message : String(error),
      }),
      { status: 500 }
    );
  }
});

function calculateSignature(
  body: string,
  secret: string
): string {
  // Monnify uses HMAC-SHA512
  const hmac = createHmac("sha512", secret);
  hmac.update(body);
  return hmac.digest("hex");
}
