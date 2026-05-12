import asyncio
import os
from langchain_groq import ChatGroq

_llm = None

def _get_llm():
    global _llm
    if _llm is None:
        key = os.getenv("GROQ_API_KEY", "")
        if key:
            _llm = ChatGroq(model="llama-3.3-70b-versatile",
                            temperature=0.2, max_tokens=200,
                            api_key=key)
    return _llm

def _describe_weather(temp: float, humidity: float) -> str:
    if temp > 35 and humidity < 30: return "el jaw 7ar barsha w el hawa jaf - el shems tekteh"
    if temp > 30 and humidity < 40: return "el jaw 7ar w el hawa nashef - el shems 7arga"
    if temp > 25 and humidity < 55: return "el jaw fared w chams, chwaya 7ar"
    if temp < 15:                   return "el jaw bared, mich 7ar barsha"
    if humidity > 75:               return "el jaw reteb, fi shwiya berd fi el hawa"
    return f"el jaw m3addel, {temp:.0f} daraja"

def _describe_rain(precip: float) -> str:
    if precip == 0:   return "am6ar: ma jach 7ata 9tar wahd - sama safi"
    if precip < 5:    return "am6ar: chwaya 9tar bas, mich kifaya lel ard"
    if precip < 15:   return "am6ar: chwaya am6ar ja, amma el ard tekhdem akther"
    if precip < 30:   return "am6ar: am6ar behi - el ard chrebet chwaya"
    return "am6ar: am6ar kathir - el ard mabloulha behi"

def _describe_soil(awc: float) -> str:
    if awc < 0.15: return "el ard jafa jiddan - el trab yetfarrak w el shajra fi kh6ar"
    if awc < 0.25: return "el ard jafa barsha - el trab yetfarrak"
    if awc < 0.35: return "el ard chwaya jafa, el 9a3 yekhed maya"
    if awc < 0.50: return "el ard m3addla, mich jafa wala mabloulha"
    return "el ard fiha maya wafra - mabloulha behi"

def build_prompt(d: dict, consensus: dict) -> str:
    if consensus["irrigate"]:
        first_word  = "ARROS"
        liters_txt  = consensus["liters"]
        urgency_txt = {
            "critical": "el ard fi kh6ar 3adhem - lazem tarros LYOM bla ta2khir",
            "moderate": "el ard 3atshana - lazem tarros",
            "light":    "el ard tekhdem maya - arros chwaya",
        }.get(consensus["urgency"], "arros")
        order = f"ARROS - {liters_txt}"
    else:
        first_word  = "MA TARROSCH"
        urgency_txt = "el ard fiha maya kifaya - ma3andekch lazem tarros"
        order       = "MA TARROSCH - el maya kifaya lyom"

    return f"""Inti AgriSmart, expert fel fallaha tunisiya.
Haki Tounsi BASIT - bhal jar ma3ak fel 7ouma.

===== ORDRE ABSOLU =====
El 9arrar el 3ilmi el nha2i: {order}
AWWAL KELMA fi jawbek LAZEM tkoun: "{first_word}"
HARAM 3lik tbadel hada el 9arrar. HARAM.
========================

QAWA3ED SARI7A:
1. KELMA LULA = "{first_word}" - mchi ghirha
2. Behi il ya de la pluie: "{urgency_txt}"
3. MA TSTA3MILCH: deficit / ET0 / AWC / ML / mm / chiffres
4. 2 jumel BASS - mchi akther
5. Khattem bi: "Rabbi ywaffaq el 7arth!" wella "Rabbi ybarek!"

WD3IYA FEL 7A9I9A:
- Blad: {d.get('station', '?')}
- El jaw: {_describe_weather(d.get('temperature_mean', 20), d.get('humidity', 50))}
- {_describe_rain(d.get('precip_7d', 0))}
- El ard: {_describe_soil(d.get('available_water_capacity', 0.3))}

JAWBEK (KELMA LULA = "{first_word}" - LAZEM):"""

async def call_groq(prompt: str) -> str:
    llm = _get_llm()
    if llm is None:
        return "GROQ_API_KEY not configured - cannot generate advice."
    loop = asyncio.get_event_loop()
    try:
        resp = await loop.run_in_executor(None, lambda: llm.invoke(prompt))
        return resp.content
    except Exception as e:
        return f"[Groq error]: {e}"
