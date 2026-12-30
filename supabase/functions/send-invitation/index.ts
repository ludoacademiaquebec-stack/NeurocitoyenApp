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


function echapper(t: string) {
  return t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

function versHtml(sujet: string, texte: string) {
  const lignes = texte.split("\n");
  let corps = "";
  let modules = "";
  for (const brute of lignes) {
    const l = brute.trim();
    if (!l) continue;
    if (l.startsWith("Invitation —") || l.startsWith("Rappel —")) continue;
    if (l.startsWith("Ligue Panafricaine")) break;
    let h = echapper(l).replace(
      /(https?:\/\/[^\s]+)/g,
      '<a href="$1" style="color:#0A5C4B;font-weight:bold;">$1</a>',
    );
    if (l.startsWith("•")) {
      modules += `<div style="padding:8px 14px;border-left:3px solid #C9A24A;background:#FFFFFF;margin:6px 0;font-size:15px;color:#1A1A1A;">${h.replace(/^•\s*/, "")}</div>`;
      continue;
    }
    if (modules) { corps += `<div style="margin:14px 0;">${modules}</div>`; modules = ""; }
    if (l.includes("IMPORTANT")) {
      corps += `<div style="background:#F3E9CF;border:1px solid #C9A24A;border-radius:10px;padding:14px 16px;margin:14px 0;font-size:15px;line-height:1.6;color:#1A1A1A;">${h}</div>`;
    } else {
      corps += `<p style="margin:0 0 14px;font-size:15px;line-height:1.65;color:#1A1A1A;">${h}</p>`;
    }
  }
  if (modules) corps += `<div style="margin:14px 0;">${modules}</div>`;
  const titre = echapper(sujet.replace(/^Inviter · /, "Invitation — ").replace(/^Rappeler · /, "Rappel — "));
  return `<!DOCTYPE html><html lang="fr"><body style="margin:0;padding:24px 12px;background:#EFE7D6;font-family:Georgia,'Times New Roman',serif;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0"><tr><td align="center">
<table role="presentation" width="640" cellpadding="0" cellspacing="0" style="max-width:640px;width:100%;background:#FBF7EE;border-radius:16px;overflow:hidden;border:1px solid #E3D5B8;">
<tr><td style="background:#06332E;padding:22px 28px;text-align:center;">
<img src="https://neurocitoyenapp.africa-neuro-educ.org/assets/assets/logo_ianel.png" height="58" alt="IANEL" style="background:#FFFFFF;border-radius:10px;padding:6px;vertical-align:middle;">
&nbsp;&nbsp;
<img src="https://neurocitoyenapp.africa-neuro-educ.org/assets/assets/logo_ligue.jpg" height="58" alt="Ligue Panafricaine de la Neurocitoyenneté" style="background:#FFFFFF;border-radius:10px;padding:6px;vertical-align:middle;">
<div style="color:#C9A24A;font-size:11px;letter-spacing:3px;margin-top:14px;">LIGUE PANAFRICAINE DE LA NEUROCITOYENNETÉ</div>
<div style="color:#FFFFFF;font-size:13px;margin-top:4px;">IANEL — Institut Africain pour la Neuroéducation, la Neurocitoyenneté et la Ludopédagogie</div>
</td></tr>
<tr><td style="height:4px;background:#C9A24A;"></td></tr>
<tr><td style="padding:30px 34px 10px;">
<h1 style="margin:0 0 20px;font-size:24px;line-height:1.3;color:#06332E;">${titre}</h1>
${corps}
</td></tr>
<tr><td style="padding:18px 34px 28px;border-top:1px solid #E3D5B8;">
<div style="font-size:15px;color:#06332E;font-weight:bold;">Ligue Panafricaine de la Neurocitoyenneté — IANEL</div>
<div style="font-size:13px;color:#555555;margin-top:4px;">Former des citoyens conscients, puis leur donner les moyens d’agir ensemble.</div>
<div style="font-size:13px;margin-top:8px;"><a href="mailto:info@africa-neuro-educ.org" style="color:#0A5C4B;">info@africa-neuro-educ.org</a> · <a href="https://neurocitoyenapp.africa-neuro-educ.org" style="color:#0A5C4B;">neurocitoyenapp.africa-neuro-educ.org</a></div>
</td></tr>
</table>
</td></tr></table>
</body></html>`;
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
      html: versHtml(sujet, texte),
    });
    await client.close();
    return json({ ok: true, envoyes: emails.length });
  } catch (e) {
    return json({ error: `${e}` }, 500);
  }
});
