import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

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

    const { user_id } = await req.json();
    if (!user_id || typeof user_id !== "string") {
      return json({ error: "user_id manquant" }, 400);
    }
    if (user_id === user.id) {
      return json({ error: "Vous ne pouvez pas supprimer votre propre compte" }, 400);
    }

    const { data: cible } = await admin
      .from("users").select("id, pseudo, email, role_systeme")
      .eq("id", user_id).maybeSingle();
    const roleCible = `${cible?.role_systeme ?? ""}`;
    if (roleCible === "super_admin" || roleCible === "superadmin") {
      return json({ error: "Impossible de supprimer un superadmin" }, 400);
    }

    // Tables bloquantes (FK sans cascade), dans l'ordre
    const etapes: Array<[string, () => PromiseLike<{ error: unknown }>]> = [
      ["filleuls parrain_id NULL", () =>
        admin.from("users").update({ parrain_id: null }).eq("parrain_id", user_id)],
      ["cooptations parrain", () =>
        admin.from("cooptations").delete().eq("parrain_id", user_id)],
      ["cooptations filleul", () =>
        admin.from("cooptations").delete().eq("filleul_id", user_id)],
      ["participations_defis user", () =>
        admin.from("participations_defis").delete().eq("user_id", user_id)],
      ["participations_defis validateur", () =>
        admin.from("participations_defis").delete().eq("validateur_id", user_id)],
      ["defis lanceur", () =>
        admin.from("defis").delete().eq("lanceur_id", user_id)],
      ["propositions", () =>
        admin.from("propositions").delete().eq("created_by", user_id)],
      ["wallet_transactions", () =>
        admin.from("wallet_transactions").delete().eq("user_id", user_id)],
      ["ia_demandes_non_trouvees", () =>
        admin.from("ia_demandes_non_trouvees").delete().eq("user_id", user_id)],
      ["masa_livraisons responsable NULL", () =>
        admin.from("masa_livraisons").update({ responsable_cite_id: null })
          .eq("responsable_cite_id", user_id)],
    ];
    for (const [nom, fn] of etapes) {
      const { error } = await fn();
      if (error) {
        return json({ error: `Étape ${nom} : ${(error as { message?: string }).message ?? error}` }, 500);
      }
    }

    // Profil public (les FK en cascade suivent, les NULL aussi)
    if (cible) {
      const { error } = await admin.from("users").delete().eq("id", user_id);
      if (error) return json({ error: `Suppression profil : ${error.message}` }, 500);
    }

    // Traces admin éventuelles, sans bloquer
    await admin.from("admin_sessions").delete().eq("user_id", user_id);
    await admin.from("admin_profiles").delete().eq("id", user_id);

    // Compte Auth (mot de passe)
    const { error: authError } = await admin.auth.admin.deleteUser(user_id);
    if (authError && !`${authError.message}`.toLowerCase().includes("not found")) {
      return json({
        ok: false,
        profil_supprime: !!cible,
        error: `Profil supprimé, mais compte Auth non supprimé : ${authError.message}`,
      }, 500);
    }

    return json({
      ok: true,
      pseudo: cible?.pseudo ?? null,
      email: cible?.email ?? null,
      profil_supprime: !!cible,
      auth_supprime: !authError,
    });
  } catch (e) {
    return json({ error: `${e}` }, 500);
  }
});
