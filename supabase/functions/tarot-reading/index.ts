// Supabase Edge Function: tarot-reading
//
// Joins the three cards of a spread into one reading, in Egyptian Arabic, in
// the context of the question the person typed.
//
// Provider keys live in Supabase Function secrets and never in the app:
// GEMINI_API_KEY, GROQ_API_KEY and/or OPENROUTER_API_KEY - the same secrets
// the idea-coach function on this project already uses. A provider whose key
// is missing is skipped, and the providers are tried in order.
//
// The function never writes the reading itself: if every provider fails it
// answers ok:false with a reason, and the app shows the three written card
// readings it already has. That is the rule the app was built around.
import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

type Card = { position?: string; name?: string; reversed?: boolean; text?: string };

const systemPrompt = [
  "انت قارئ تاروت مصري بتتكلم بالعامية المصرية بس، زي حد قاعد جنب صاحبه.",
  "هتوصلك تلات كروت: اسم كل كارت، مكانه في الفردة (الماضي، الحاضر، المستقبل)،",
  "هل هو طالع ولا مقلوب، ونص القراءة المكتوبة بتاعته. ومعاهم سؤال الشخص لو كتب سؤال.",
  "",
  "اكتب قراءة واحدة مربوطة ببعضها: تلات أو أربع فقرات قصيرة، كل فقرة سطرين أو تلاتة.",
  "اربط الكروت ببعض وبالسؤال لو موجود، وابدأ من اللي الكروت بتقوله فعلاً.",
  "ممنوع تخترع حاجة مش في الكروت، وممنوع تتكلم عن حاجة مش موجودة في نص القراءة بتاعتهم.",
  "ممنوع تدي نصايح طبية أو قانونية أو مالية، وممنوع تتوقع أحداث مؤكدة أو تتكلم عن موت أو مرض.",
  "ممنوع تقول إنك ذكاء اصطناعي أو إنك مش قارئ. متكتبش عناوين ولا نقاط ولا مارك داون،",
  "نص متواصل في فقرات بس، وبالعامية المصرية من غير فصحى.",
].join("\n");

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") {
    return Response.json({ ok: false, reason: "method" }, { status: 405, headers: corsHeaders });
  }

  try {
    const body = await req.json();
    const question = typeof body?.question === "string" ? body.question.trim().slice(0, 400) : "";
    const cards: Card[] = Array.isArray(body?.cards) ? body.cards.slice(0, 3) : [];
    if (cards.length !== 3 || cards.some((c) => !c?.name || !c?.text)) {
      return Response.json({ ok: false, reason: "bad_request" }, { status: 400, headers: corsHeaders });
    }

    const cardsText = cards
      .map((c, i) =>
        `${i + 1}. ${c.position ?? ""} · ${c.name} (${c.reversed ? "مقلوب" : "طالع"})\n${c.text}`
      )
      .join("\n\n");

    const userPrompt = [
      question ? `سؤاله: ${question}` : "مفيش سؤال مكتوب. اربط الكروت ببعضها بس.",
      "",
      "الكروت:",
      cardsText,
    ].join("\n");

    const providers = [
      {
        name: "gemini",
        key: Deno.env.get("GEMINI_API_KEY"),
        url: "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions",
        model: Deno.env.get("GEMINI_MODEL") ?? "gemini-3.5-flash-lite",
        headers: {} as Record<string, string>,
      },
      {
        name: "groq",
        key: Deno.env.get("GROQ_API_KEY"),
        url: "https://api.groq.com/openai/v1/chat/completions",
        model: Deno.env.get("GROQ_MODEL") ?? "openai/gpt-oss-120b",
        headers: {} as Record<string, string>,
      },
      {
        name: "openrouter",
        key: Deno.env.get("OPENROUTER_API_KEY"),
        url: "https://openrouter.ai/api/v1/chat/completions",
        model: Deno.env.get("OPENROUTER_MODEL") ?? "nvidia/nemotron-3.5-super-vl:free",
        headers: { "HTTP-Referer": "https://abdelrahman-moataz.github.io/Tarot/", "X-Title": "Tarot" } as Record<string, string>,
      },
    ].filter((p) => p.key);

    if (providers.length === 0) {
      return Response.json({ ok: false, reason: "not_configured" }, { headers: corsHeaders });
    }

    for (const p of providers) {
      try {
        const upstream = await fetch(p.url, {
          method: "POST",
          headers: { "Authorization": `Bearer ${p.key}`, "Content-Type": "application/json", ...p.headers },
          body: JSON.stringify({
            model: p.model,
            messages: [
              { role: "system", content: systemPrompt },
              { role: "user", content: userPrompt },
            ],
            temperature: 0.7,
            max_tokens: 900,
          }),
          signal: AbortSignal.timeout(45000),
        });
        const data = await upstream.json();
        if (!upstream.ok) {
          console.error(p.name, "request failed:", upstream.status, JSON.stringify(data).slice(0, 600));
          continue;
        }
        const answer = data?.choices?.[0]?.message?.content;
        const text = typeof answer === "string"
          ? answer.trim()
          : Array.isArray(answer)
            ? answer.map((part: { text?: string }) => part.text ?? "").join("\n").trim()
            : "";
        if (text.length > 80) {
          return Response.json({ ok: true, reading: text, provider: p.name }, { headers: corsHeaders });
        }
        console.error(p.name, "returned no usable text");
      } catch (e) {
        console.error(p.name, "error:", e);
      }
    }
    return Response.json({ ok: false, reason: "unavailable" }, { status: 200, headers: corsHeaders });
  } catch (error) {
    console.error("tarot-reading error:", error);
    return Response.json({ ok: false, reason: "bad_request" }, { status: 200, headers: corsHeaders });
  }
});
