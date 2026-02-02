// Edge Function: on-exam-created (DISABLED)
// This function is disabled but kept for reference
// Last working version is in git history

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';

// CORS Headers
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, GET, OPTIONS, PUT, DELETE',
};

serve(async (req) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  // Function disabled - just return success without doing anything
  console.log('⚠️ on-exam-created function is DISABLED');

  return new Response(
    JSON.stringify({
      message: 'This function is disabled. Notifications are now handled by send-exam-reminders function.',
      status: 'disabled'
    }),
    {
      status: 200,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' }
    }
  );
});
