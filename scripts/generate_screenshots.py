#!/usr/bin/env python3
"""Render 20 App Store marketing screenshots (1290x2796) across EN, DE, ES, FR via headless Google Chrome."""
import base64
import html
import pathlib
import subprocess
import tempfile

ROOT = pathlib.Path("/Users/zhangjie/Desktop/anti/ProofSnap")
ASSETS = ROOT / "docs" / "assets"
OUT_ROOT = ROOT / "AppStore" / "Screenshots"
DOCS_OUT_ROOT = ROOT / "docs" / "assets" / "screenshots"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

LOCALES = {
    "en": {
        "before": "BEFORE", "after": "AFTER", "ghost": "Ghost 35%",
        "s1_tag": "GHOST OVERLAY CAMERA",
        "s1_h": "Line Up Perfect\nBefore & After Shots",
        "s1_sub": "Semi-transparent Before guide locks the exact same angle in seconds.",
        "s2_tag": "100% OFFLINE PROOF",
        "s2_h": "Timestamp & GPS Proof\nZero Cell Signal Needed",
        "s2_sub": "Mark pre-existing scratches & stains. Works fast in basements & garages.",
        "s2_title": "Sarah Miller", "s2_area1": "Kitchen & Oven", "s2_area2": "SUV Driver Cabin",
        "s2_markup": "Existing mark noted",
        "s2_rev1_l": "COLLECTED (MO)", "s2_rev1_v": "$3,450",
        "s2_rev2_l": "PENDING", "s2_rev2_v": "$420",
        "s2_rev3_l": "PROTECTED", "s2_rev3_v": "24",
        "s3_tag": "PDF + INSTANT INVOICE",
        "s3_h": "Clean PDF Reports\n& Built-In Invoices",
        "s3_sub": "No app ads on PDFs. Add your logo, tax, and Zelle / Venmo / IBAN info.",
        "s3_inv": "INVOICE SUMMARY", "s3_i1": "Kitchen Deep Clean", "s3_i2": "Oven Interior Degrease",
        "s3_total": "TOTAL DUE", "s3_pay": "Zelle: sparkle@demo.com",
        "s4_tag": "DISPUTE PROTECTION",
        "s4_h": "Client Sign-Off\nRight on Your Screen",
        "s4_sub": "Capture digital approval signatures and reuse repeat clients in 1 tap.",
        "s4_sig_t": "Job Acceptance Signature", "s4_signed": "VERIFIED SIGNED",
        "s4_rep": "Repeat Client Book", "s4_rep_s": "Saved once • 1-tap next visit",
        "s5_tag": "WIN MORE BOOKINGS",
        "s5_h": "1-Tap Social Posts\n& 5s Slider Videos",
        "s5_sub": "Export branded 4:5 / 9:16 collages and wipe-transition MP4 reels.",
        "s5_btn": "Export 5s Slider Video (MP4)",
        "s5_co": "Shine Auto Detailing", "s5_ph": "(512) 555-0194 • @shineauto",
    },
    "de": {
        "before": "VORHER", "after": "NACHHER", "ghost": "Überl. 35%",
        "s1_tag": "ÜBERLAGERUNGS-KAMERA",
        "s1_h": "Perfekte Vorher-\nNachher-Winkel",
        "s1_sub": "Halbtransparentes Vorher-Bild für identische Perspektiven in Sekunden.",
        "s2_tag": "100 % OFFLINE-SICHER",
        "s2_h": "Zeitstempel & GPS\nOhne Empfang nutzbar",
        "s2_sub": "Vorschäden markieren. Läuft sofort im Keller, Garage & auf Baustellen.",
        "s2_title": "Familie Weber", "s2_area1": "Küche & Backofen", "s2_area2": "SUV Fahrersitz",
        "s2_markup": "Vorschaden dokumentiert",
        "s2_rev1_l": "KASSIERT (MO)", "s2_rev1_v": "3.450 €",
        "s2_rev2_l": "OFFEN", "s2_rev2_v": "420 €",
        "s2_rev3_l": "GESICHERT", "s2_rev3_v": "24",
        "s3_tag": "PDF + SOFORTRECHNUNG",
        "s3_h": "Saubere Fotodoku\n& PDF-Rechnung",
        "s3_sub": "Ohne Fremdwerbung. Mit Firmenlogo, MwSt., IBAN & PayPal.",
        "s3_inv": "RECHNUNGSÜBERSICHT", "s3_i1": "Küchen-Grundreinigung", "s3_i2": "Backofen-Entfettung",
        "s3_total": "GESAMT", "s3_pay": "IBAN: DE89 3704 0044 • PayPal",
        "s4_tag": "RECHTSSICHER",
        "s4_h": "Kundenabnahme\ndirekt per Finger",
        "s4_sub": "Digitale Unterschrift sichern & Stammkunden mit 1 Tipp wiederverwenden.",
        "s4_sig_t": "Abnahme-Unterschrift", "s4_signed": "UNTERSCHRIEBEN",
        "s4_rep": "Stammkundenbuch", "s4_rep_s": "Einmal gespeichert • 1-Tipp Auftrag",
        "s5_tag": "MEHR ANFRAGEN",
        "s5_h": "Social-Posts &\n5s Slider-Videos",
        "s5_sub": "4:5 / 9:16 Collagen & flüssige MP4-Videos mit Ihrem Firmennamen.",
        "s5_btn": "5s Slider-Video exportieren (MP4)",
        "s5_co": "Glanz Aufbereitung", "s5_ph": "0171 5550194 • @glanzauto",
    },
    "es": {
        "before": "ANTES", "after": "DESPUÉS", "ghost": "Guía 35%",
        "s1_tag": "CÁMARA CON GUÍA",
        "s1_h": "Alinea Fotos\nAntes y Después",
        "s1_sub": "La guía semitransparente te ayuda a repetir el mismo ángulo al instante.",
        "s2_tag": "100% SIN INTERNET",
        "s2_h": "Fecha, Hora y GPS\nSin Señal Celular",
        "s2_sub": "Marca daños previos con círculos. Funciona en sótanos y zonas sin red.",
        "s2_title": "Sofía Morales", "s2_area1": "Cocina y Horno", "s2_area2": "Interior SUV",
        "s2_markup": "Marca previa anotada",
        "s2_rev1_l": "COBRADO (MES)", "s2_rev1_v": "$3,450",
        "s2_rev2_l": "POR COBRAR", "s2_rev2_v": "$420",
        "s2_rev3_l": "PROTEGIDOS", "s2_rev3_v": "24",
        "s3_tag": "PDF + FACTURA RÁPIDA",
        "s3_h": "Reportes PDF Limpios\ny Factura Integrada",
        "s3_sub": "Sin anuncios en el PDF. Agrega tu logo, impuestos y Zelle / Venmo.",
        "s3_inv": "RESUMEN DE FACTURA", "s3_i1": "Limpieza profunda cocina", "s3_i2": "Desengrase de horno",
        "s3_total": "TOTAL", "s3_pay": "Zelle: brillo@demo.com",
        "s4_tag": "CERO RECLAMOS",
        "s4_h": "Firma del Cliente\nen tu Pantalla",
        "s4_sub": "Captura conformidad con el dedo y reutiliza clientes en un toque.",
        "s4_sig_t": "Firma de Aceptación", "s4_signed": "FIRMADO",
        "s4_rep": "Clientes Frecuentes", "s4_rep_s": "Guardado una vez • 1 toque",
        "s5_tag": "CONSIGUE MÁS CLIENTES",
        "s5_h": "Posts y Videos\nDeslizantes de 5s",
        "s5_sub": "Exporta collages 4:5 / 9:16 y videos MP4 con tu marca y teléfono.",
        "s5_btn": "Exportar Video Deslizante 5s",
        "s5_co": "Brillo Auto Detail", "s5_ph": "(512) 555-0194 • @brilloauto",
    },
    "fr": {
        "before": "AVANT", "after": "APRÈS", "ghost": "Calque 35%",
        "s1_tag": "CAMÉRA AVEC CALQUE",
        "s1_h": "Photos Avant/Après\nParfaitement Alignées",
        "s1_sub": "Le calque transparent verrouille le même angle en quelques secondes.",
        "s2_tag": "100 % HORS LIGNE",
        "s2_h": "Horodatage & GPS\nSans Aucun Réseau",
        "s2_sub": "Entourez les défauts existants. Rapide en sous-sol et garage.",
        "s2_title": "Claire Martin", "s2_area1": "Cuisine & Four", "s2_area2": "Habitacle SUV",
        "s2_markup": "Défaut existant noté",
        "s2_rev1_l": "ENCAISSÉ (MOIS)", "s2_rev1_v": "3 450 €",
        "s2_rev2_l": "EN ATTENTE", "s2_rev2_v": "420 €",
        "s2_rev3_l": "PROTÉGÉS", "s2_rev3_v": "24",
        "s3_tag": "PDF + FACTURE PRO",
        "s3_h": "Rapports PDF Pro\n& Factures Intégrées",
        "s3_sub": "Sans pub sur le PDF. Logo, TVA et infos IBAN / PayPal inclus.",
        "s3_inv": "RÉCAPITULATIF FACTURE", "s3_i1": "Ménage complet cuisine", "s3_i2": "Dégraissage du four",
        "s3_total": "TOTAL", "s3_pay": "IBAN: FR76 3000 6000 • PayPal",
        "s4_tag": "ZÉRO LITIGE",
        "s4_h": "Signature Client\ndirectement à l'Écran",
        "s4_sub": "Faites signer la réception et réutilisez vos clients en 1 geste.",
        "s4_sig_t": "Signature de Réception", "s4_signed": "SIGNÉ",
        "s4_rep": "Carnet Clients", "s4_rep_s": "Enregistré 1 fois • 1 geste",
        "s5_tag": "PLUS DE CHANTIERS",
        "s5_h": "Posts Réseaux &\nVidéos Slider 5s",
        "s5_sub": "Exportez des visuels 4:5 / 9:16 et vidéos MP4 à votre marque.",
        "s5_btn": "Exporter Vidéo Slider 5s (MP4)",
        "s5_co": "Éclat Auto Service", "s5_ph": "06 55 50 19 40 • @eclatauto",
    },
}


def img_data_uri(name: str) -> str:
    p = ASSETS / name
    mime = "image/jpeg" if p.suffix.lower() in (".jpg", ".jpeg") else "image/png"
    b64 = base64.b64encode(p.read_bytes()).decode("ascii")
    return f"data:{mime};base64,{b64}"


def base_css(bg: str, text_color: str = "#FFFFFF", sub_color: str = "rgba(255,255,255,0.82)") -> str:
    return f"""
    * {{ box-sizing: border-box; margin: 0; padding: 0; }}
    html, body {{
      width: 1290px; height: 2796px; overflow: hidden;
      font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", "Helvetica Neue", sans-serif;
      background: {bg}; color: {text_color};
    }}
    .canvas {{
      width: 1290px; height: 2796px; padding: 132px 84px 0;
      display: flex; flex-direction: column; align-items: center; position: relative;
    }}
    .tag {{
      font-size: 32px; font-weight: 800; letter-spacing: 0.1em;
      padding: 14px 32px; border-radius: 999px; margin-bottom: 42px;
      background: rgba(234,88,12,0.16); color: #FDBA74; border: 2px solid rgba(251,146,60,0.45);
    }}
    .tag-light {{
      background: #FFF7ED; color: #EA580C; border: 2px solid #FDBA74;
    }}
    h1 {{
      font-size: 98px; line-height: 1.07; font-weight: 900; text-align: center;
      letter-spacing: -0.03em; white-space: pre-line; margin-bottom: 34px;
    }}
    .sub {{
      font-size: 40px; line-height: 1.32; font-weight: 500; text-align: center;
      color: {sub_color}; max-width: 1020px; margin-bottom: 72px;
    }}
    .phone {{
      width: 980px; height: 1960px; border-radius: 112px;
      background: #0B0F17; padding: 26px;
      box-shadow: 0 48px 120px rgba(0,0,0,0.42), 0 0 0 4px rgba(255,255,255,0.18);
      position: relative; overflow: hidden;
    }}
    .screen {{
      width: 100%; height: 100%; border-radius: 88px; overflow: hidden;
      background: #F6F7F9; position: relative; color: #0F172A;
    }}
    .island {{
      position: absolute; top: 24px; left: 50%; transform: translateX(-50%);
      width: 240px; height: 64px; border-radius: 999px; background: #000; z-index: 20;
    }}
    .badge {{
      position: absolute; padding: 12px 26px; border-radius: 999px;
      font-size: 28px; font-weight: 900; letter-spacing: 0.05em; color: #fff;
    }}
    .b-before {{ background: rgba(15,23,42,0.88); }}
    .b-after {{ background: rgba(22,163,74,0.95); }}
    """


def build_screen_html(idx: int, d: dict, imgs: dict) -> str:
    esc = html.escape
    if idx == 1:
        css = base_css("linear-gradient(160deg, #0F172A 0%, #1E293B 58%, #334155 100%)")
        return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>{css}</style></head><body>
        <div class="canvas">
          <div class="tag">{esc(d['s1_tag'])}</div>
          <h1>{esc(d['s1_h'])}</h1>
          <p class="sub">{esc(d['s1_sub'])}</p>
          <div class="phone"><div class="screen" style="background:#0B0F17;">
            <div class="island"></div>
            <img src="{imgs['ka']}" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;">
            <img src="{imgs['kb']}" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;opacity:0.42;clip-path:inset(0 50% 0 0);">
            <div style="position:absolute;top:0;bottom:0;left:50%;width:6px;background:#EA580C;box-shadow:0 0 24px #EA580C;z-index:2;"></div>
            <div style="position:absolute;top:118px;left:50%;transform:translateX(-50%);background:rgba(22,163,74,0.94);color:#fff;padding:16px 40px;border-radius:999px;font-size:32px;font-weight:900;letter-spacing:0.06em;z-index:6;white-space:nowrap;">{esc(d['after'])}</div>
            <div style="position:absolute;bottom:290px;left:48px;right:48px;background:rgba(11,15,23,0.78);backdrop-filter:blur(12px);border-radius:36px;padding:28px 36px;display:flex;align-items:center;gap:26px;z-index:6;">
              <div style="background:#EA580C;color:#fff;padding:14px 28px;border-radius:999px;font-size:28px;font-weight:800;white-space:nowrap;">◎ {esc(d['ghost'])}</div>
              <div style="flex:1;height:10px;border-radius:999px;background:rgba(255,255,255,0.28);position:relative;">
                <div style="width:45%;height:100%;border-radius:999px;background:#EA580C;"></div>
                <div style="position:absolute;left:45%;top:50%;transform:translate(-50%,-50%);width:48px;height:48px;border-radius:50%;background:#fff;box-shadow:0 4px 12px rgba(0,0,0,.4);"></div>
              </div>
            </div>
            <div style="position:absolute;bottom:76px;left:0;right:0;display:flex;justify-content:center;align-items:center;gap:120px;z-index:6;">
              <div style="width:110px;height:110px;border-radius:50%;background:rgba(255,255,255,0.2);display:grid;place-items:center;color:#fff;font-size:48px;">▦</div>
              <div style="width:168px;height:168px;border-radius:50%;border:10px solid #fff;display:grid;place-items:center;"><div style="width:130px;height:130px;border-radius:50%;background:#EA580C;"></div></div>
              <div style="width:110px;height:110px;border-radius:50%;background:rgba(255,255,255,0.2);display:grid;place-items:center;color:#fff;font-size:48px;">⚡</div>
            </div>
          </div></div>
        </div></body></html>"""

    if idx == 2:
        css = base_css("linear-gradient(170deg, #F6F7F9 0%, #E2E8F0 100%)", "#0F172A", "#475569")
        return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>{css}</style></head><body>
        <div class="canvas">
          <div class="tag tag-light">{esc(d['s2_tag'])}</div>
          <h1>{esc(d['s2_h'])}</h1>
          <p class="sub">{esc(d['s2_sub'])}</p>
          <div class="phone"><div class="screen" style="padding:118px 42px 0;">
            <div class="island"></div>
            <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:22px;">
              <div>
                <div style="font-size:44px;font-weight:900;">{esc(d['s2_title'])}</div>
                <div style="font-size:25px;font-weight:700;color:#EA580C;font-variant-numeric:tabular-nums;">SA-2026-0042 • 1420 Congress Ave</div>
              </div>
              <div style="background:#DCFCE7;color:#15803D;padding:12px 24px;border-radius:999px;font-size:24px;font-weight:800;white-space:nowrap;">✓ 100% Offline</div>
            </div>

            <div style="display:grid;grid-template-columns:1.15fr 1fr 0.72fr;gap:14px;margin-bottom:24px;">
              <div style="background:#fff;border-radius:24px;padding:18px 22px;border:2px solid #E2E8F0;">
                <div style="font-size:19px;font-weight:800;color:#64748B;">{esc(d['s2_rev1_l'])}</div>
                <div style="font-size:38px;font-weight:900;color:#16A34A;font-variant-numeric:tabular-nums;">{esc(d['s2_rev1_v'])}</div>
              </div>
              <div style="background:#fff;border-radius:24px;padding:18px 22px;border:2px solid #E2E8F0;">
                <div style="font-size:19px;font-weight:800;color:#64748B;">{esc(d['s2_rev2_l'])}</div>
                <div style="font-size:38px;font-weight:900;color:#EA580C;font-variant-numeric:tabular-nums;">{esc(d['s2_rev2_v'])}</div>
              </div>
              <div style="background:#fff;border-radius:24px;padding:18px 22px;border:2px solid #E2E8F0;">
                <div style="font-size:19px;font-weight:800;color:#64748B;">{esc(d['s2_rev3_l'])}</div>
                <div style="font-size:38px;font-weight:900;color:#0F172A;font-variant-numeric:tabular-nums;">{esc(d['s2_rev3_v'])}</div>
              </div>
            </div>

            <div style="background:#fff;border-radius:36px;padding:26px;border:2px solid #E2E8F0;margin-bottom:24px;box-shadow:0 8px 24px rgba(15,23,42,.05);">
              <div style="display:flex;justify-content:space-between;margin-bottom:18px;">
                <div style="font-size:32px;font-weight:800;">{esc(d['s2_area1'])}</div>
                <div style="color:#16A34A;font-size:34px;font-weight:900;">✓</div>
              </div>
              <div style="display:grid;grid-template-columns:1fr 1fr;gap:18px;">
                <div style="position:relative;border-radius:24px;overflow:hidden;height:440px;">
                  <img src="{imgs['kb']}" style="width:100%;height:100%;object-fit:cover;">
                  <div class="badge b-before" style="top:18px;left:18px;font-size:22px;padding:8px 18px;">{esc(d['before'])}</div>
                  <div style="position:absolute;top:145px;left:95px;width:145px;height:115px;border:8px solid #DC2626;border-radius:50%;"></div>
                  <div style="position:absolute;bottom:16px;left:16px;right:16px;background:rgba(0,0,0,0.68);color:#fff;font-size:20px;font-weight:700;padding:10px 14px;border-radius:14px;font-variant-numeric:tabular-nums;">2026-12-25 10:14 • GPS</div>
                </div>
                <div style="position:relative;border-radius:24px;overflow:hidden;height:440px;">
                  <img src="{imgs['ka']}" style="width:100%;height:100%;object-fit:cover;">
                  <div class="badge b-after" style="top:18px;left:18px;font-size:22px;padding:8px 18px;">{esc(d['after'])}</div>
                  <div style="position:absolute;bottom:16px;left:16px;right:16px;background:rgba(0,0,0,0.68);color:#fff;font-size:20px;font-weight:700;padding:10px 14px;border-radius:14px;font-variant-numeric:tabular-nums;">2026-12-25 12:40 • GPS</div>
                </div>
              </div>
              <div style="margin-top:16px;display:inline-block;background:#FEE2E2;color:#B91C1C;padding:8px 20px;border-radius:999px;font-size:22px;font-weight:800;">● {esc(d['s2_markup'])}</div>
            </div>

            <div style="background:#fff;border-radius:36px;padding:26px;border:2px solid #E2E8F0;box-shadow:0 8px 24px rgba(15,23,42,.05);">
              <div style="font-size:32px;font-weight:800;margin-bottom:18px;">{esc(d['s2_area2'])}</div>
              <div style="display:grid;grid-template-columns:1fr 1fr;gap:18px;">
                <div style="position:relative;border-radius:24px;overflow:hidden;height:430px;">
                  <img src="{imgs['cb']}" style="width:100%;height:100%;object-fit:cover;">
                  <div class="badge b-before" style="top:18px;left:18px;font-size:22px;padding:8px 18px;">{esc(d['before'])}</div>
                </div>
                <div style="position:relative;border-radius:24px;overflow:hidden;height:430px;">
                  <img src="{imgs['ca']}" style="width:100%;height:100%;object-fit:cover;">
                  <div class="badge b-after" style="top:18px;left:18px;font-size:22px;padding:8px 18px;">{esc(d['after'])}</div>
                </div>
              </div>
            </div>
          </div></div>
        </div></body></html>"""

    if idx == 3:
        css = base_css("linear-gradient(160deg, #EA580C 0%, #C2410C 100%)")
        return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>{css}</style></head><body>
        <div class="canvas">
          <div class="tag" style="background:rgba(255,255,255,0.2);color:#fff;border-color:rgba(255,255,255,0.45);">{esc(d['s3_tag'])}</div>
          <h1>{esc(d['s3_h'])}</h1>
          <p class="sub">{esc(d['s3_sub'])}</p>
          <div class="phone"><div class="screen" style="background:#E2E8F0;padding:120px 38px 0;">
            <div class="island"></div>
            <div style="background:#fff;border-radius:28px;padding:48px;box-shadow:0 24px 60px rgba(15,23,42,.18);height:1640px;">
              <div style="display:flex;justify-content:space-between;align-items:flex-start;margin-bottom:28px;">
                <div style="display:flex;align-items:center;gap:22px;">
                  <div style="width:92px;height:92px;border-radius:22px;background:#0F172A;color:#fff;display:grid;place-items:center;font-size:44px;font-weight:900;">S</div>
                  <div>
                    <div style="font-size:40px;font-weight:900;">Sparkle Pros</div>
                    <div style="font-size:24px;color:#64748B;">(512) 555-0194 • sparkle@demo.com</div>
                  </div>
                </div>
                <div style="text-align:right;">
                  <div style="font-size:28px;font-weight:900;color:#EA580C;font-variant-numeric:tabular-nums;">SA-2026-0042</div>
                  <div style="font-size:22px;color:#64748B;">2026-12-25</div>
                </div>
              </div>
              <div style="height:8px;background:#EA580C;border-radius:99px;margin-bottom:36px;"></div>

              <div style="display:grid;grid-template-columns:1fr 1fr;gap:22px;margin-bottom:44px;">
                <div style="position:relative;border-radius:20px;overflow:hidden;height:520px;">
                  <img src="{imgs['kb']}" style="width:100%;height:100%;object-fit:cover;">
                  <div class="badge b-before" style="top:16px;left:16px;font-size:22px;padding:8px 18px;">{esc(d['before'])}</div>
                </div>
                <div style="position:relative;border-radius:20px;overflow:hidden;height:520px;">
                  <img src="{imgs['ka']}" style="width:100%;height:100%;object-fit:cover;">
                  <div class="badge b-after" style="top:16px;left:16px;font-size:22px;padding:8px 18px;">{esc(d['after'])}</div>
                </div>
              </div>

              <div style="font-size:26px;font-weight:800;color:#64748B;letter-spacing:0.08em;margin-bottom:18px;">{esc(d['s3_inv'])}</div>
              <div style="background:#0F172A;color:#fff;padding:18px 24px;border-radius:14px 14px 0 0;display:flex;justify-content:space-between;font-size:24px;font-weight:800;">
                <span>Service</span><span>Amount</span>
              </div>
              <div style="padding:26px 24px;border-bottom:2px solid #E2E8F0;display:flex;justify-content:space-between;font-size:30px;font-weight:600;">
                <span>{esc(d['s3_i1'])}</span><span style="font-variant-numeric:tabular-nums;">$140.00</span>
              </div>
              <div style="padding:26px 24px;background:#F8FAFC;border-bottom:2px solid #E2E8F0;display:flex;justify-content:space-between;font-size:30px;font-weight:600;">
                <span>{esc(d['s3_i2'])}</span><span style="font-variant-numeric:tabular-nums;">$45.00</span>
              </div>
              <div style="padding:34px 24px;display:flex;justify-content:space-between;align-items:center;">
                <span style="font-size:36px;font-weight:900;">{esc(d['s3_total'])}</span>
                <span style="font-size:52px;font-weight:900;color:#EA580C;font-variant-numeric:tabular-nums;">$185.00</span>
              </div>

              <div style="background:#FFF7ED;border:3px solid #FDBA74;border-radius:20px;padding:28px 30px;margin-top:24px;">
                <div style="font-size:22px;font-weight:900;color:#EA580C;margin-bottom:8px;">PAYMENT</div>
                <div style="font-size:30px;font-weight:700;color:#0F172A;">{esc(d['s3_pay'])}</div>
              </div>
              <div style="margin-top:40px;display:flex;justify-content:center;">
                <div style="background:#DCFCE7;color:#15803D;padding:16px 34px;border-radius:999px;font-size:26px;font-weight:900;">✓ Zero App Watermarks • Clean PDF</div>
              </div>
            </div>
          </div></div>
        </div></body></html>"""

    if idx == 4:
        css = base_css("linear-gradient(170deg, #0F172A 0%, #115E59 100%)")
        return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>{css}</style></head><body>
        <div class="canvas">
          <div class="tag" style="background:rgba(22,163,74,0.22);color:#86EFAC;border-color:rgba(134,239,172,0.45);">{esc(d['s4_tag'])}</div>
          <h1>{esc(d['s4_h'])}</h1>
          <p class="sub">{esc(d['s4_sub'])}</p>
          <div class="phone"><div class="screen" style="padding:128px 46px 0;">
            <div class="island"></div>
            <div style="background:#fff;border-radius:36px;padding:44px;border:2px solid #E2E8F0;margin-bottom:36px;box-shadow:0 12px 32px rgba(15,23,42,.08);">
              <div style="display:flex;justify-content:space-between;align-items:center;gap:16px;margin-bottom:28px;">
                <div style="font-size:34px;font-weight:900;">{esc(d['s4_sig_t'])}</div>
                <div style="background:#DCFCE7;color:#15803D;padding:10px 22px;border-radius:999px;font-size:21px;font-weight:900;white-space:nowrap;flex-shrink:0;">✓ {esc(d['s4_signed'])}</div>
              </div>
              <div style="background:#F8FAFC;border:3px dashed #CBD5E1;border-radius:26px;height:420px;display:grid;place-items:center;">
                <svg viewBox="0 0 600 220" width="680" height="250" fill="none">
                  <path d="M55 155 C95 75, 130 45, 145 125 C155 170, 175 110, 205 95 C235 80, 225 145, 265 135 C295 128, 310 65, 340 125 C360 165, 385 118, 420 120 C465 122, 495 112, 545 102" stroke="#0F172A" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/>
                </svg>
              </div>
              <div style="margin-top:26px;font-size:26px;color:#475569;font-weight:700;font-variant-numeric:tabular-nums;">Sarah Miller  •  2026-12-25 12:42</div>
            </div>

            <div style="background:#fff;border-radius:36px;padding:40px;border:2px solid #E2E8F0;margin-bottom:36px;">
              <div style="font-size:34px;font-weight:900;margin-bottom:8px;">{esc(d['s4_rep'])}</div>
              <div style="font-size:26px;color:#475569;margin-bottom:28px;">{esc(d['s4_rep_s'])}</div>
              <div style="display:flex;flex-direction:column;gap:20px;">
                <div style="display:flex;align-items:center;gap:22px;background:#F8FAFC;padding:24px;border-radius:22px;">
                  <div style="width:76px;height:76px;border-radius:50%;background:#FFEDD5;color:#EA580C;display:grid;place-items:center;font-size:34px;font-weight:900;">S</div>
                  <div style="flex:1;"><div style="font-size:30px;font-weight:800;">Sarah Miller</div><div style="font-size:24px;color:#64748B;">1420 Congress Ave • 4 jobs</div></div>
                  <div style="font-size:44px;color:#EA580C;font-weight:900;">+</div>
                </div>
                <div style="display:flex;align-items:center;gap:22px;background:#F8FAFC;padding:24px;border-radius:22px;">
                  <div style="width:76px;height:76px;border-radius:50%;background:#DBEAFE;color:#2563EB;display:grid;place-items:center;font-size:34px;font-weight:900;">M</div>
                  <div style="flex:1;"><div style="font-size:30px;font-weight:800;">Mark Vance</div><div style="font-size:24px;color:#64748B;">880 Oakwood Dr • 7 jobs</div></div>
                  <div style="font-size:44px;color:#EA580C;font-weight:900;">+</div>
                </div>
                <div style="display:flex;align-items:center;gap:22px;background:#F8FAFC;padding:24px;border-radius:22px;">
                  <div style="width:76px;height:76px;border-radius:50%;background:#DCFCE7;color:#16A34A;display:grid;place-items:center;font-size:34px;font-weight:900;">L</div>
                  <div style="flex:1;"><div style="font-size:30px;font-weight:800;">Lisa Park</div><div style="font-size:24px;color:#64748B;">215 Pine St • 2 jobs</div></div>
                  <div style="font-size:44px;color:#EA580C;font-weight:900;">+</div>
                </div>
              </div>
            </div>
          </div></div>
        </div></body></html>"""

    # Screen 5 — Branded Social Post & 5s Slider Video
    css = base_css("linear-gradient(155deg, #1E293B 0%, #0F172A 100%)")
    return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>{css}</style></head><body>
    <div class="canvas">
      <div class="tag">{esc(d['s5_tag'])}</div>
      <h1>{esc(d['s5_h'])}</h1>
      <p class="sub">{esc(d['s5_sub'])}</p>
      <div class="phone"><div class="screen" style="background:#F6F7F9;padding:124px 44px 0;">
        <div class="island"></div>
        <div style="border-radius:36px;overflow:hidden;box-shadow:0 28px 70px rgba(15,23,42,.28);background:#0F172A;margin-bottom:44px;">
          <div style="position:relative;height:1120px;overflow:hidden;">
            <img src="{imgs['ca']}" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;">
            <div style="position:absolute;inset:0;clip-path:inset(0 50% 0 0);">
              <img src="{imgs['cb']}" style="width:100%;height:100%;object-fit:cover;">
            </div>
            <div class="badge b-before" style="top:32px;left:32px;">{esc(d['before'])}</div>
            <div class="badge b-after" style="top:32px;right:32px;">{esc(d['after'])}</div>
            <div style="position:absolute;top:0;bottom:0;left:50%;width:8px;background:#fff;transform:translateX(-50%);"></div>
            <div style="position:absolute;top:50%;left:50%;transform:translate(-50%,-50%);width:104px;height:104px;border-radius:50%;background:#fff;border:7px solid #EA580C;display:grid;place-items:center;font-size:44px;font-weight:900;color:#EA580C;box-shadow:0 8px 24px rgba(0,0,0,.4);">↔</div>
          </div>
          <div style="height:10px;background:#EA580C;"></div>
          <div style="padding:40px 44px;display:flex;align-items:center;gap:28px;">
            <div style="width:92px;height:92px;border-radius:20px;background:#EA580C;color:#fff;display:grid;place-items:center;font-size:44px;font-weight:900;">S</div>
            <div>
              <div style="font-size:40px;font-weight:900;color:#fff;">{esc(d['s5_co'])}</div>
              <div style="font-size:28px;font-weight:700;color:#FDBA74;">{esc(d['s5_ph'])}</div>
            </div>
          </div>
        </div>

        <div style="display:flex;gap:18px;margin-bottom:32px;">
          <div style="flex:1;background:#0F172A;color:#fff;text-align:center;padding:24px;border-radius:24px;font-size:28px;font-weight:800;">4:5 Post</div>
          <div style="flex:1;background:#fff;color:#475569;text-align:center;padding:24px;border-radius:24px;font-size:28px;font-weight:800;border:2px solid #E2E8F0;">9:16 Story</div>
        </div>

        <div style="background:#EA580C;color:#fff;text-align:center;padding:34px;border-radius:28px;font-size:34px;font-weight:900;box-shadow:0 12px 30px rgba(234,88,12,.35);">
          ▶  {esc(d['s5_btn'])}
        </div>
      </div></div>
    </div></body></html>"""


def main():
    imgs = {
        "kb": img_data_uri("demo_kitchen_before.jpg"),
        "ka": img_data_uri("demo_kitchen_after.jpg"),
        "cb": img_data_uri("demo_car_before.jpg"),
        "ca": img_data_uri("demo_car_after.jpg"),
    }

    with tempfile.TemporaryDirectory() as tmp:
        tmp_dir = pathlib.Path(tmp)
        for lang, d in LOCALES.items():
            out_dir = OUT_ROOT / lang
            out_dir.mkdir(parents=True, exist_ok=True)
            for idx in range(1, 6):
                html_file = tmp_dir / f"{lang}_0{idx}.html"
                out_png = out_dir / f"0{idx}.png"
                html_file.write_text(build_screen_html(idx, d, imgs), encoding="utf-8")
                cmd = [
                    CHROME,
                    "--headless=new",
                    "--disable-gpu",
                    "--no-sandbox",
                    "--hide-scrollbars",
                    "--force-device-scale-factor=1",
                    "--window-size=1290,2796",
                    "--virtual-time-budget=2000",
                    f"--screenshot={out_png}",
                    html_file.as_uri(),
                ]
                subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                docs_dir = DOCS_OUT_ROOT / lang
                docs_dir.mkdir(parents=True, exist_ok=True)
                (docs_dir / f"0{idx}.png").write_bytes(out_png.read_bytes())
                print(f"Rendered {out_png} + docs copy ({out_png.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
