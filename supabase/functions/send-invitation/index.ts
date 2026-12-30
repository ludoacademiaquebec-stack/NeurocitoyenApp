import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { SMTPClient } from "https://deno.land/x/denomailer@1.6.0/mod.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  try {
    const authHeader = req.headers.get("Authorization") ?? "";
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_ANON_KEY")!,
      { global: { headers: { Authorization: authHeader } } },
    );
    const { data: { user } } = await supabase.auth.getUser();
    if (!user) return json({ error: "Non connecté" }, 401);

    const admin = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );
    const { data: profil } = await admin
      .from("users").select("role_systeme").eq("id", user.id).single();
    const role = `${profil?.role_systeme ?? ""}`;
    if (role !== "super_admin" && role !== "superadmin") {
      return json({ error: "Réservé au superadmin" }, 403);
    }

    const { destinataires, sujet, texte } = await req.json();
    const emails: string[] = Array.isArray(destinataires)
      ? destinataires.filter((e: string) => typeof e === "string" && e.includes("@"))
      : [];
    if (emails.length === 0) return json({ error: "Aucun destinataire" }, 400);
    if (!sujet || !texte) return json({ error: "Sujet ou texte manquant" }, 400);

    const client = new SMTPClient({
      connection: {
        hostname: "mail.africa-neuro-educ.org",
        port: 465,
        tls: true,
        auth: {
          username: "info@africa-neuro-educ.org",
          password: Deno.env.get("SMTP_PASSWORD")!,
        },
      },
    });

    await client.send({
      from: "Ligue Panafricaine de la Neurocitoyenneté <info@africa-neuro-educ.org>",
      to: "info@africa-neuro-educ.org",
      bcc: emails,
      subject: sujet,
      content: texte,
    });
    await client.close();
    return json({ ok: true, envoyes: emails.length });
  } catch (e) {
    return json({ error: `${e}` }, 500);
  }
});
