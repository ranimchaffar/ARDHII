"""
LLM-backed services for the livestock pillar.

Two related capabilities, sharing one Gemini client:
    triage       — natural-language follow-up: severity, urgency, advice
    summarise    — condense a long consultation into 3 bullet points

If GEMINI_API_KEY is not set, both functions fall back to a deterministic
template response so the API never crashes — `is_available()` reports
whether the live model can be called.
"""
from __future__ import annotations
import threading
from typing import Optional

from core.config import GEMINI_API_KEY


_CLIENT_CACHE = None
_CLIENT_LOCK = threading.Lock()
_MODEL_NAME = "gemini-2.5-flash"  # fast, cheap, multilingual, stable  # fast, cheap, multilingual


def is_available() -> bool:
    """Whether a real Gemini call can be made."""
    return bool(GEMINI_API_KEY)


def _client():
    """Lazy-load the genai client. Returns None if no API key."""
    global _CLIENT_CACHE
    if not GEMINI_API_KEY:
        return None
    if _CLIENT_CACHE is not None:
        return _CLIENT_CACHE
    with _CLIENT_LOCK:
        if _CLIENT_CACHE is not None:
            return _CLIENT_CACHE
        try:
            from google import genai
            _CLIENT_CACHE = genai.Client(api_key=GEMINI_API_KEY)
            return _CLIENT_CACHE
        except Exception as e:
            print(f"[llm] failed to initialise Gemini client: {e}")
            return None


# ── Prompts ─────────────────────────────────────────────────────────

_SYSTEM_PROMPT = """You are VetBot, an AI veterinary triage assistant.
You provide preliminary guidance only — you are NOT a replacement for a
licensed veterinarian. Always recommend in-person consultation for
serious cases.

Style:
- Plain language, no medical jargon unless explained.
- Direct and reassuring, like an experienced vet nurse.
- Maximum 4–5 short paragraphs.
- Use bullet points for action items.
- Match the user's language (English / French / Arabic).

For every diagnosis you receive, structure your response as:
1. **Severity** (Mild / Moderate / Severe / Emergency)
2. **What's likely happening** — explain in one paragraph
3. **What to do now** — 3–5 actionable bullets
4. **When to see a vet** — clear urgency signal
"""


def _triage_user_prompt(case: dict, language: str) -> str:
    disease = case.get("disease") or case.get("disease_group") or "unknown"
    confidence = case.get("confidence", 0) * 100
    animal = case.get("animal_type", "animal")

    parts = [f"Diagnosis: {disease} ({confidence:.0f}% confidence)"]
    parts.append(f"Animal: {animal}")

    symptoms = case.get("symptoms") or []
    if symptoms:
        parts.append(f"Reported symptoms: {', '.join(symptoms)}")

    vitals = []
    if case.get("body_temperature"):
        vitals.append(f"Temp {case['body_temperature']}°C")
    if case.get("heart_rate"):
        vitals.append(f"HR {case['heart_rate']} bpm")
    if vitals:
        parts.append(f"Vitals: {', '.join(vitals)}")

    parts.append(f"\nRespond in: {language}")
    parts.append("Provide a triage report following the structure above.")
    return "\n".join(parts)


def _fallback_triage(case: dict, language: str) -> str:
    """Deterministic fallback when Gemini is unavailable."""
    disease = case.get("disease") or case.get("disease_group") or "unknown condition"
    confidence = case.get("confidence", 0) * 100

    if language == "French":
        return (
            f"**Sévérité :** Modérée\n\n"
            f"Le modèle suggère **{disease}** avec une confiance de {confidence:.0f}%. "
            f"Une consultation vétérinaire est recommandée pour confirmer le diagnostic.\n\n"
            f"**À faire maintenant :**\n"
            f"• Isoler l'animal des autres animaux\n"
            f"• Surveiller l'appétit et l'hydratation\n"
            f"• Noter l'évolution des symptômes\n\n"
            f"**Consulter un vétérinaire** dans les 24-48 heures."
        )
    if language == "Arabic":
        return (
            f"**الشدة:** متوسطة\n\n"
            f"يقترح النموذج **{disease}** بثقة {confidence:.0f}%. "
            f"يُوصى بزيارة الطبيب البيطري لتأكيد التشخيص.\n\n"
            f"**ما يجب فعله الآن:**\n"
            f"• عزل الحيوان عن الحيوانات الأخرى\n"
            f"• مراقبة الشهية والترطيب\n"
            f"• تسجيل تطور الأعراض\n\n"
            f"**استشر طبيبًا بيطريًا** خلال 24-48 ساعة."
        )
    return (
        f"**Severity:** Moderate\n\n"
        f"The model suggests **{disease}** with {confidence:.0f}% confidence. "
        f"A veterinary consultation is recommended to confirm the diagnosis.\n\n"
        f"**What to do now:**\n"
        f"• Isolate the animal from others\n"
        f"• Monitor appetite and hydration\n"
        f"• Track how symptoms evolve\n\n"
        f"**See a vet** within the next 24–48 hours.\n\n"
        f"_(Note: detailed AI triage is unavailable — GEMINI_API_KEY not configured. "
        f"This is a generic recommendation.)_"
    )


def triage(case: dict, language: str = "English") -> str:
    """
    Generate a triage report for a diagnosis.

    Parameters
    ----------
    case : dict
        Must include at least 'disease' or 'disease_group' and 'confidence'.
        May also include 'animal_type', 'symptoms' (list), 'body_temperature',
        'heart_rate'.
    language : str
        English | French | Arabic.
    """
    client = _client()
    if client is None:
        return _fallback_triage(case, language)

    try:
        response = client.models.generate_content(
            model=_MODEL_NAME,
            contents=[_SYSTEM_PROMPT, _triage_user_prompt(case, language)],
        )
        return response.text or _fallback_triage(case, language)
    except Exception as e:
        print(f"[llm.triage] Gemini call failed: {e}")
        return _fallback_triage(case, language)


# ── Chatbot (multi-turn) ────────────────────────────────────────────

def chat(messages: list[dict], language: str = "English") -> str:
    """
    Multi-turn chat with the user. The latest message is the user's question;
    earlier messages are the conversation history.

    Each message is {role: 'user'|'assistant', content: str}.
    """
    client = _client()
    if client is None:
        return _fallback_chat(messages, language)

    # Build a single prompt — Gemini's simple text API handles multi-turn fine
    history = "\n\n".join(
        f"{'User' if m['role'] == 'user' else 'VetBot'}: {m['content']}"
        for m in messages
    )

    full_prompt = (
        _SYSTEM_PROMPT
        + f"\n\nRespond in: {language}.\n\n"
        + "Conversation so far:\n"
        + history
        + "\n\nVetBot:"
    )

    try:
        response = client.models.generate_content(
            model=_MODEL_NAME,
            contents=[full_prompt],
        )
        return (response.text or "").strip() or _fallback_chat(messages, language)
    except Exception as e:
        print(f"[llm.chat] Gemini call failed: {e}")
        return _fallback_chat(messages, language)


def _fallback_chat(messages: list[dict], language: str) -> str:
    if language == "French":
        return ("Je ne peux pas répondre en détail pour le moment "
                "(GEMINI_API_KEY non configuré). Veuillez consulter "
                "un vétérinaire pour des questions spécifiques.")
    if language == "Arabic":
        return ("لا أستطيع الرد بالتفصيل الآن (GEMINI_API_KEY غير مهيأ). "
                "يرجى استشارة طبيب بيطري للأسئلة المحددة.")
    return ("I can't respond in detail right now (GEMINI_API_KEY not "
            "configured). Please consult a veterinarian for specific questions.")


# ── Summarisation ───────────────────────────────────────────────────

def summarise(text: str, language: str = "English", max_bullets: int = 3) -> str:
    """
    Summarise a long consultation/note into bullet points.
    """
    if not text or len(text.strip()) < 30:
        return text  # too short to summarise

    client = _client()
    if client is None:
        return _fallback_summarise(text, language, max_bullets)

    prompt = (
        f"Summarise the following veterinary consultation in {max_bullets} "
        f"clear bullet points. Write in {language}. Keep each bullet under "
        f"20 words. Focus on diagnosis, action items, and next steps.\n\n"
        f"---\n{text}\n---"
    )

    try:
        response = client.models.generate_content(
            model=_MODEL_NAME,
            contents=[prompt],
        )
        return (response.text or "").strip() or _fallback_summarise(text, language, max_bullets)
    except Exception as e:
        print(f"[llm.summarise] Gemini call failed: {e}")
        return _fallback_summarise(text, language, max_bullets)


def _fallback_summarise(text: str, language: str, max_bullets: int) -> str:
    sentences = [s.strip() for s in text.replace("\n", " ").split(".") if s.strip()]
    bullets = sentences[:max_bullets]
    return "\n".join(f"• {b}" for b in bullets) if bullets else text
