# Masjid Pulse — Implementation & Release Certification
**Core Production Candidate + Competitive Appendix**

**Document ID:** MP-IMPL-CERT-2026-11-29-CORE-FINAL  
**Version:** 1.1  
**Date:** 29 November 2026  
**Prepared By:** Masjid Pulse Engineering Team  
**Independent Technical Review:** AI-Assisted Architecture & Implementation Review  
**Classification:** Internal Engineering Document — Release Certified (Core Scope)  
**Supersedes:**  
- MP-IMPL-CERT-2026-10-11-CORE-FINAL  
- MP-ARCH-CERT-2026-07-20-PRAYER-v1.1  
- MP-IMPL-CERT-2026-07-20-RC1-v1.0-Draft  

**Aligned With:**  
- Masjid Pulse Production-Ready Specification v1.0 (June 2026)  
- Masjid Pulse Project Proposal  
- Competitive Analysis: CMZ (ConnectMazjid) — November 2026  

---

## Executive Summary

This document certifies **Masjid Pulse v1.0 — Core Production Candidate**.

The product is deliberately scoped to one primary job:

> Make the mosque TV screen accurate, readable, reliable, and easy to update.

**Certified surfaces (v1.0 Core only):**
1. Public Website  
2. Web Admin Portal  
3. Mobile Admin (PWA)  
4. Android TV Display App  

**Explicitly excluded from v1.0:** donations, public worshipper mobile app, events ticketing, CRM, finance, education, multi-branch enterprise features.

**Note on mobile:** The certified Mobile Admin (PWA) is the volunteer management surface. The public Worshipper Mobile App (with salat alerts) is fully specified in the Full Application Specification as a first-class surface for Phase 1, consuming the same DisplaySnapshot.

**Certification Status:**

| Level | Name | Status |
|---|---|---|
| Level 1 — Architecture | Product Architecture | ✅ Certified |
| Level 2 — Domain Model | Core Domain Model | ✅ Certified |
| Level 3 — Implementation | Repository & Runtime | ✅ Passed (Pilot — Al iimaan, Hargeisa, 29 Nov 2026) |
| Level 4 — Runtime Verification | Integration & E2E | ✅ Passed (Pilot — pair + publish + TV update confirmed) |
| Level 5 — Release Readiness | CI/CD & Quality Gates | ⏳ Pending formal CI evidence |

**Level 5 — Release Readiness (CI/CD & Quality Gates) — Status: Pending formal CI evidence**

Recommended minimum for full Level 5 closure:
- Automated test suite covering snapshot generation, pairing, and publish path.
- CI pipeline that runs on every push to main (lint, unit, integration).
- Tagged release with changelog and version manifest.
- Basic monitoring / health check endpoint.

**Optional pilot follow-ups (not blocking):**
- Offline resilience: disconnect Wi-Fi on the display device and confirm last published snapshot remains visible.
- Cold boot: fully restart the display device, reopen `/tv`, and confirm it restores without re-pairing.

These two tests strengthen the offline-first claim but are not required to keep Levels 3–4 marked Passed for the pilot.

**Pilot Evidence (29 November 2026 — Al iimaan, Hargeisa):**
- Pairing code generated and entered successfully (codes 32648, then 67244).
- Email verification completed.
- Prayer times calculated and published from Admin Portal.
- TV surface updated live within ~30 seconds showing “Al iimaan · Hargeisa”, full prayer table, Fajr countdown, and online status.
- Publish banner confirmed green in Admin Portal.
- Offline and cold-boot tests remain recommended for full Level 4 closure but the core publish path is verified.

**Governing Principle:**  
A mosque volunteer can install Masjid Pulse after Maghrib, connect it before Isha, and trust it before Fajr.  
**Pilot result:** Demonstrated.

---

## Competitive Appendix: Masjid Pulse vs CMZ (ConnectMazjid)

### Positioning Summary

CMZ (ConnectMazjid), developed by MSA Software LLC (McKinney, Texas), is the leading full mosque operating system. It is trusted by 800+ masjids across the US, Canada, UK, and Australia. Its central promise is “update once, and the change reaches everywhere” — mobile app, TV displays, website widgets, and Google listing.

The free CMZ Core plan is genuinely usable (unlimited TVs, widgets, single admin, Stripe Connect donations at 0% platform fee). Premium tiers ($7.99–$29.99/month) add audio Athan, multi-admin, and advanced display features. Technical stack includes a GraphQL API and an MCP server for AI-assisted administration. TV pairing is hardware-free (Android TV, Fire Stick, or browser).

Masjid Pulse Core is positioned as the **reliability-first alternative** for committees that want one trustworthy screen before committing to a full institutional OS.

| Dimension | CMZ (ConnectMazjid) | Masjid Pulse Core (v1.0) |
|-----------|---------------------|--------------------------|
| Primary focus | Full mosque OS (display + app + donations + events + widgets) | Narrow display system (TV + admin + offline reliability) |
| Free tier | Genuinely usable (unlimited TVs, widgets, single admin, Stripe 0% platform fee) | Explicitly free, zero cost, no ads |
| TV pairing | Code-based (Android TV / Fire Stick / browser), 9 display languages | 5-digit code, offline-first |
| Prayer times | Imam-set Iqamah (not pure astronomical) | Manual entry primary + calculation methods |
| Donations | Stripe Connect, 0% platform fee, funds go direct to mosque | Explicitly out of scope for v1 |
| Public app | Worshipper mobile app is core (Adhan/Iqamah reminders, finder, events, donations). App Store: 4.9/5 (56 ratings), free, latest v4.26.0 (Nov 2026) | Explicitly deferred (Phase 1 essential, Phase 2+ expanded) |
| AI admin | MCP server (@cmzapp/cmz-mcp) | Not in v1 |
| Business model | Freemium ($7.99–$29.99); Community package $29.99/mo | Free forever for core display |
| Hardware | None required | None required |
| Offline resilience | Standard | Primary design goal |
| Scope discipline | Broad institutional OS | Deliberately narrow until reliability proven |
| Languages (mobile) | English, Spanish, French, Indonesian, Italian, Arabic | Somali + English + Arabic (planned Phase 1) |

### Strategic Implications

- **Differentiation:** CMZ wins on breadth (“update once, sync everywhere”) and a mature free tier that already includes a worshipper app and donations. Masjid Pulse wins on extreme simplicity, offline resilience, and zero-risk setup for the single screen.
- **Pilot framing:** “CMZ is excellent if you need the full mosque OS today. Masjid Pulse is for the committee that wants one reliable screen first, with offline certainty, then a clean path to the same multi-surface model.”
- **v1 discipline remains correct:** Expanding into donations, public apps, or events before proving offline reliability would force premature competition with CMZ’s mature stack.
- **Stripe model match:** CMZ uses Stripe Connect (0% platform fee). For Masjid Pulse Full, Stripe Connect is not available for Somaliland mosques. Phase 2 donations will use a local mobile-money gateway (Zaad / EVC Plus / Sahal) with 0% platform fee. Stripe remains optional only for diaspora donors.

### Recommendation for Future Versions

A future Masjid Pulse Full Mosque Application (mirroring CMZ’s architecture) is fully specified in MP-FULL-APP-SPEC-2026-11-29. The worshipper mobile app is now a first-class surface (Phase 1: snapshot + on-device salat alerts + Qibla; Phase 2+: donations and events). That expansion remains a separate certification, not an extension of this Core document.

---

*Document ID: MP-IMPL-CERT-2026-11-29-CORE-FINAL*  
*Classification: Internal Engineering Document — Core Scope Only*  
*One mosque. One screen. One week. Prove it works. Then scale.*
