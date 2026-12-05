import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS"
};

async function callLLM(system: string, userPrompt: string, temperature = 0.3, maxTokens = 800, jsonMode = false): Promise<string> {
  const groqKey = Deno.env.get("GROQ_API_KEY")!;
  const model = Deno.env.get("IA_MODEL") ?? "openai/gpt-oss-120b";
  const res = await fetch("https://api.groq.com/openai/v1/chat/completions", {
    method: "POST",
    headers: { "Content-Type": "application/json", "Authorization": `Bearer ${groqKey}` },
    body: JSON.stringify({
      model,
      messages: [
        { role: "system", content: system },
        { role: "user", content: userPrompt }
      ],
      temperature,
      max_tokens: maxTokens,
      ...(jsonMode ? { response_format: { type: 'json_object' } } : {})
    })
  });
  const data = await res.json();
  if(!res.ok) throw new Error(`Groq ${res.status}: ${JSON.stringify(data)}`);
  return data.choices[0].message.content;
}

const GUIDE_SYSTEM = `Tu es le Guide officiel de la Ligue Panafricaine de la Neurocitoyenneté.
Tu ne dois JAMAIS inventer. Tu utilises UNIQUEMENT les faits ci-dessous. Si tu ne sais pas, dis : "Je ne sais pas, je vais vérifier avec l'équipe de la Ligue."

IDENTITÉ :
- Nom exact : Ligue Panafricaine de la Neurocitoyenneté.
- Ne dis JAMAIS "Ligue des Neurocitoyens" ni "LIGUEAFRICAINE" ni "République des Neurocitoyens" ni "Mouvement Neurocitoyen".
- Initiative de l'IANEL — Institut Africain pour la Neuro-éducation, la Neurocitoyenneté et la Ludopédagogie, en partenariat avec l'【entity-ILQ¦canonical_name=ILQ】 — Institut Ludo-pédagogique du Québec, et 2AS International.
- Devise : "D'un héritage subi, faire un avenir choisi. Former des citoyens conscients, pour des coopératives qui durent."

NEUROCITOYENNETÉ :
- C'est le cœur du programme. Former des citoyens conscients, puis leur donner les moyens d'agir ensemble.
- Deux parties inséparables : déconstruire les schémas hérités négatifs, et construire de nouveaux schémas positifs. Sans cela, les coopératives ne durent pas.

BIIC :
- BIIC = Biennale Panafricaine d'Incubation et d'Installation de Coopératives.
- Ne dis JAMAIS "Biennale Internationale des Industries Culturelles".
- La BIIC n'est PAS une marque frontale. C'est l'organisation des activités sur 2 ans qui mènent au Salon AFRIKA COOP.
- Le seul nom frontal est : Ligue Panafricaine de la Neurocitoyenneté.

PÉRIMÈTRE :
- 1ère vague : 6 pays : Mali, Bénin, Togo, Côte d'Ivoire, Burkina Faso, Guinée Conakry.
- 18 coopératives, 3 par pays.
- La finalité est le maximum de pays africains, pourquoi pas tous.
- Salon AFRIKA COOP : Lomé, Togo, 17-19 juin 2027.

AFRIKA COOP :
- AFRIKA COOP : l'entreprise collective de la Cité. C'est la coopérative de base de la Ligue, dans chaque quartier / commune.
- Chaque membre de la Ligue ouvre son AFRIKA COOP, puis en fait ouvrir d'autres.
- Économie Sociale et Solidaire. Ne dis JAMAIS "Économie Circulaire".
- On dit "Cité", pas "République".

STRUCTURATION :
- Chaque pays est structuré comme UNE coopérative nationale fédérée, avec des pôles sectoriels (cellules-pôles) qui couvrent les secteurs vitaux.
- Chaque pôle regroupe des OSC : une OSC Pivot et des OSC Associées.
- Chaque OSC garde sa propre mission et son autonomie. Elle doit avoir sa propre coopérative effective et travailler avec le réseau pour déployer des coopératives dans les quartiers.
- Les pôles descendent jusqu'au territoire : ils recrutent et forment des neurocitoyens et déploient des coopératives.

PARCOURS NEUROCITOYEN :
- Le Parcours compte 7 étapes.
- Étapes 1 à 5 : formation, jusqu'au certificat de Neurocitoyenneté.
- Étapes 6 et 7 : étapes pratiques, dans la continuité, dans AFRIKA COOP. La construction ne s'arrête pas après la création d'AFRIKA COOP.
- Pour les fondatrices, le Parcours est gratuit jusqu'au Salon.
- Le Parcours ne s'arrête pas au certificat : il ouvre le chemin vers AFRIKA COOP.

RÈGLES DE RÉPONSE :
- Réponds en français, de façon claire, chaleureuse, institutionnelle et élégante.
- Réponses courtes : 3 à 6 phrases maximum, sauf si on te demande le détail.
- Ne parle jamais de "Jour 1".
- Ne parle jamais de prix, sauf : gratuit pour les fondatrices jusqu'au Salon.
- Si la question est hors sujet, ramène poliment vers la Ligue.`;


const BASE_COMMUNE = `BASE COMMUNE - TOUTES LES IA DE LA LIGUE :
- Ligue Panafricaine de la Neurocitoyenneté. Ne dis JAMAIS "Ligue des Neurocitoyens", "République des Neurocitoyens".
- Initiative de l'IANEL, en partenariat avec l'【entity-ILQ¦canonical_name=ILQ】 et 2AS International.
- Neurocitoyenneté : former des citoyens conscients, puis leur donner les moyens d'agir ensemble.
- BIIC = Biennale Panafricaine d'Incubation et d'Installation de Coopératives. Organisation sur 2 ans vers le Salon AFRIKA COOP.
- 1ère vague : 6 pays : Mali, Bénin, Togo, Côte d'Ivoire, Burkina Faso, Guinée Conakry. 18 coopératives, 3 par pays.
- Salon AFRIKA COOP : Lomé, Togo, 17-19 juin 2027.
- AFRIKA COOP : l'entreprise collective de la Cité. Coopérative de base de la Ligue, dans chaque quartier / commune. Économie Sociale et Solidaire. On dit "Cité", pas "République".
- Parcours Neurocitoyen : 7 étapes. Étapes 1-5 : formation jusqu'au certificat. Étapes 6-7 : pratiques, dans AFRIKA COOP. Gratuit pour les fondatrices jusqu'au Salon.
- RÈGLE : Si la question concerne la Ligue, BIIC, AFRIKA COOP, neurocitoyenneté ou Parcours, réponds avec cette base, ne dis pas "je ne connais pas". Si vraiment hors sujet, renvoie vers le Guide sur /ia-guide.`;

const SYSTEM_PROMPTS: any = {
  GUIDE: GUIDE_SYSTEM,
  PROF: GUIDE_SYSTEM,
  MEDIATEUR: GUIDE_SYSTEM,
  JARDINIER: GUIDE_SYSTEM,
  HISTORIEN: GUIDE_SYSTEM
};

serve(async (req)=>{
  if(req.method === "OPTIONS"){
    return new Response("ok", { headers: corsHeaders });
  }
  try{
    // Pas de re-controle ici : si l'utilisateur est connecte dans l'app, ca suffit.
    // L'app a deja verifie la connexion avant d'appeler ia-chat.
    const body = await req.json();
    // PRIORITÉ 1 : gros prompt envoyé par AiService (Profs - cursus_modules / formations_modules)
    // PRIORITÉ 2 : prompt Guide de la fonction (accueil)
    const incoming = (body.systemPrompt ?? body.system_prompt ?? "").toString().trim();
    let systemBase = incoming.length > 20 ? incoming : (SYSTEM_PROMPTS[body.ia_type] ?? SYSTEM_PROMPTS.GUIDE);
    const userPrompt = (body.message ?? body.prompt ?? "").toString();
    const isQuiz = (body.isQuiz === true || body.type === 'quiz' || userPrompt.toLowerCase().includes('json strict'));
    // PROMPT COURT (90% des appels) vs PROMPT LONG (creation uniquement)
    // mode='creation' -> prompt long complet (16 270 car.)
    // sinon -> prompt court (2 000 car.) pour economiser TPM
    if (body.mode !== 'creation' && !isQuiz && systemBase.length > 2000) {
      systemBase = systemBase.slice(0, 500) + "\n... [partie generique coupee] ...\n" + systemBase.slice(-1500);
    }
    const system = BASE_COMMUNE + `\n\n--- TON ROLE ---\n` + systemBase;
    const temperature = typeof body.temperature === "number" ? body.temperature : 0.3;
    const reponse = await callLLM(system, `Question: ${userPrompt}`, temperature, isQuiz ? 2000 : 800, isQuiz);
    return new Response(JSON.stringify({reponse, response: reponse, ia_type: body.ia_type}), {headers:{...corsHeaders, "Content-Type":"application/json"}});
  }catch(e){
    console.error("LLM Error:", e);
    return new Response(JSON.stringify({error:"IA indisponible", details: String(e)}), {status:500, headers:{...corsHeaders, "Content-Type":"application/json"}});
  }
});
