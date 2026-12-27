# SnapAfter — App Store Connect 上架与变现执行手册（直接复制粘贴版）

本手册与项目内 [ProofSnap.storekit](../ProofSnapApp/Resources/ProofSnap.storekit)、[ASO_METADATA.md](ASO_METADATA.md)、[REVIEW_NOTES.md](REVIEW_NOTES.md) 和 [IAP_Review_Screenshot.png](IAP_Review_Screenshot.png) 完全对齐。

---

## 1. 订阅群组与 3 个内购商品配置（直接照填）

### 订阅群组（Subscription Group）
- **Reference Name**：`SnapAfter Pro`
- **Localization（4 国语言显示名）**：`SnapAfter Pro`

### 商品 1：`io.github.zhangjie00712.snapafter.pro.annual`（自动续期订阅 · 主推）
- **Reference Name**：`SnapAfter Pro Annual`
- **Duration**：`1 Year`
- **Price（Base USD）**：`$39.99 / year`
- **Introductory Offer（免费试用）**：`Free Trial` · `1 Week (7 Days)` · 适用于全部国家/地区 · 新订户
- **Review Screenshot**：上传 [IAP_Review_Screenshot.png](IAP_Review_Screenshot.png)（`1290×2796`）

| Locale | Display Name（≤30 字符） | Description（≤45 字符） |
| --- | --- | --- |
| English (U.S.) | `SnapAfter Pro Annual` | `Unlimited jobs, invoices & 5s videos.` |
| German | `SnapAfter Pro Jahr` | `Unbegrenzte Jobs, PDFs & 5s-Videos.` |
| Spanish (Mexico) | `SnapAfter Pro Anual` | `Trabajos, PDFs y videos ilimitados.` |
| French | `SnapAfter Pro Annuel` | `Projets, PDF et vidéos illimités.` |

### 商品 2：`io.github.zhangjie00712.snapafter.pro.monthly`（自动续期订阅）
- **Reference Name**：`SnapAfter Pro Monthly`
- **Duration**：`1 Month`
- **Price（Base USD）**：`$6.99 / month`
- **Review Screenshot**：上传 [IAP_Review_Screenshot.png](IAP_Review_Screenshot.png)

| Locale | Display Name（≤30 字符） | Description（≤45 字符） |
| --- | --- | --- |
| English (U.S.) | `SnapAfter Pro Monthly` | `Monthly Pro access, cancel anytime.` |
| German | `SnapAfter Pro Monat` | `Monatlicher Pro-Zugang, flexibel.` |
| Spanish (Mexico) | `SnapAfter Pro Mensual` | `Acceso Pro mensual sin permanencia.` |
| French | `SnapAfter Pro Mensuel` | `Accès Pro mensuel sans engagement.` |

### 商品 3：`io.github.zhangjie00712.snapafter.pro.lifetime`（非消耗型买断 Non-Consumable）
- **Reference Name**：`SnapAfter Pro Lifetime`
- **Price（Base USD）**：`$69.99`（One-Time Purchase）
- **Review Screenshot**：上传 [IAP_Review_Screenshot.png](IAP_Review_Screenshot.png)

| Locale | Display Name（≤30 字符） | Description（≤45 字符） |
| --- | --- | --- |
| English (U.S.) | `SnapAfter Pro Lifetime` | `Pay once, keep all Pro tools forever.` |
| German | `SnapAfter Pro Einmalig` | `Einmal zahlen, Pro für immer nutzen.` |
| Spanish (Mexico) | `SnapAfter Pro Vitalicio` | `Pago único, Pro para siempre.` |
| French | `SnapAfter Pro À vie` | `Paiement unique, Pro à vie.` |

> **关键提示**：首次提交 `1.0.0` 时，务必在 App Store Connect 的 **版本提交页面 → In-App Purchases and Subscriptions** 勾选上述全部 3 个商品，和二进制包一起提交审核！

---

## 2. 中国大陆个人开发者收款 / 税务 / 降抽成清单

1. **Paid Apps Agreement（付费 App 协议）**
   - 路径：App Store Connect → **Business** → **Agreements** → 同意 **Paid Apps**。
2. **国内银行美元电汇（SWIFT）收款**
   - 推荐：招商银行 / 建设银行 / 中国银行 个人一类储蓄卡（无需美国银行账户）。
   - 填入银行官方英文名称、SWIFT Code（如招行 `CMBCCNBS`）和银行卡号（账号货币选 `USD`）。
3. **美国税务表格 `W-8BEN`（中美税收协定必勾！）**
   - 在 **Tax Forms → U.S. Tax Forms** 选择个人非美国居民，填写 `W-8BEN`。
   - **TIN（纳税人识别号）**：填写本人中国居民身份证号（Foreign TIN）。
   - **Treaty Claim（税收协定）**：勾选适用中美税收协定（Article 11/12 Royalties），可将美国区预扣税从 **30% 降至 10%**。
4. **App Store Small Business Program（15% 低抽成必申！）**
   - 申请地址：`https://developer.apple.com/app-store/small-business-program/`
   - 年净收入低于 \$100 万美元的新开发者几乎自动获批，苹果佣金从 **30% 降至 15%**。

---

## 3. App Store Connect 核心必填字段速查表

| 字段 | 填写值 |
| --- | --- |
| **Bundle ID** | `io.github.zhangjie00712.snapafter`（与 Xcode Signing 一致） |
| **Primary Category** | `Business`（商业） |
| **Secondary Category** | `Productivity`（效率） |
| **Age Rating** | `4+`（全部选 None / No） |
| **Export Compliance** | `No`（不使用自定义/非豁免加密） |
| **App Privacy 营养标签** | `Data Not Collected`（与 `PrivacyInfo.xcprivacy` 一致） |
| **Privacy Policy URL** | `https://zhangjie00712-eng.github.io/proofsnap/privacy.html` |
| **Support URL** | `https://zhangjie00712-eng.github.io/proofsnap/support.html` |
| **Marketing URL** | `https://zhangjie00712-eng.github.io/proofsnap/` |
| **App Review Notes** | 直接复制 [REVIEW_NOTES.md](REVIEW_NOTES.md) |
| **Screenshots (6.7" / 6.9" iPhone only)** | `AppStore/Screenshots/{en,de,es,fr}/01.png`–`05.png`（20 张已备好，已设为仅 iPhone 无需 iPad 截图） |
| **Copyright** | `© 2026 SnapAfter` |

---

## 4. 冷启动获客：3 条 15 秒无出镜短视频脚本（TikTok / Reels / Shorts）

配图素材可直接使用 `docs/assets/demo_kitchen_{before,after}.jpg`、`docs/assets/demo_car_{before,after}.jpg` 和 [reddit_comparison_card.png](MarketingAssets/reddit_comparison_card.png)。

### 脚本 1：省钱痛点型（主攻 CompanyCam 流失用户）
- **0–3s（强钩子字幕）**：*"Stop paying $79/mo just to take Before & After job photos."*
- **3–9s（录屏演示）**：展示打开 Ghost Overlay 对齐厨房油污对比 → 一键拖出干净 PDF 账单 + 红色 `PAID` 章。
- **9–13s（对比卡）**：切出 [reddit_comparison_card.png](MarketingAssets/reddit_comparison_card.png)（`$39.99/yr vs $756+/yr`）。
- **13–15s（CTA）**：*"Works 100% offline. Try 3 real jobs free — SnapAfter on iOS."*

### 脚本 2：家政爽感变形型（主攻 Solo Cleaners）
- **0–3s（强钩子字幕）**：*"How solo cleaners stop getting blamed for old scratches."*
- **3–10s（对比滑块）**：全屏播放炉灶脏→净 Before/After 滑块动画（右上角带 GPS 时间戳）。
- **10–15s（CTA）**：*"Send 1 clean PDF receipt + Google review link in 10 seconds. Link in bio."*

### 脚本 3：汽美防扯皮型（主攻 Mobile Detailers）
- **0–3s（强钩子字幕）**：*"Client said we scratched their SUV… so I opened SnapAfter."*
- **3–10s（功能演示）**：展示 SUV 座椅污垢→精洗前后对比 + 划痕红圈批注 + 5s MP4 导出。
- **10–15s（CTA）**：*"Zero cloud subscription. $69.99 lifetime or 7-day free trial."*

---

## 5. 上架首周 Reddit / Facebook 社区发布日历

> **防封原则**：不要硬发广告链接，先发价值帖/工具对比图 [reddit_comparison_card.png](MarketingAssets/reddit_comparison_card.png)，在评论区回答问题并送 5–10 个 Promo Code 换真实反馈和评分。

| 天数 | 社区 / 渠道 | 配图 | 话术来源 |
| --- | --- | --- | --- |
| Day 1 | `r/sweatystartup` | `reddit_comparison_card.png` | [MARKETING_KIT.md](MARKETING_KIT.md) 英文痛点帖 |
| Day 2 | `r/housecleaning` / `r/CleaningTips` | 厨房对比图 | 分享 move-out 验房防扯皮模板 + 3 free jobs |
| Day 3 | `r/AutoDetailing` | SUV 对比图 | 分享接车划痕留证 + 5s 客户宣传片工作流 |
| Day 4 | Facebook Local Cleaners / Detailers Groups | `reddit_comparison_card.png` | 评论区互动送 30 天免费试用兑换码 |
| Day 5 | 西语清洁/汽美社群（US Hispanic / MX） | `AppStore/Screenshots/es/` | [MARKETING_KIT.md](MARKETING_KIT.md) 西语帖 |
| Day 6 | 德语 Handwerker / Gebäudereinigung 社群 | `AppStore/Screenshots/de/` | [MARKETING_KIT.md](MARKETING_KIT.md) 德语帖 |
| Day 7 | Google Search Console 提交 `sitemap.xml` | — | 提交 `https://zhangjie00712-eng.github.io/proofsnap/sitemap.xml` 收录 3 个 SEO 专题页 |

---

## 6. 持续变现进阶：2026 Apple Retention Messaging & Win-Back Offers 配置

SnapAfter 已在设置页内置原生 StoreKit 2 `.manageSubscriptionsSheet(...)`，并实现本地 **Day-5 免费试用提醒**。上线后可在 **App Store Connect** 零代码发版开启以下两项官方留存工具：

1. **Retention Messaging（取消拦截消息，App Store Connect → Subscriptions → SnapAfter Pro Annual → Retention Messaging）**
   - 当老订户准备在系统设置里取消订阅时，直接展示你的挽留文案 + 优惠（例如：`Keep protecting your jobs — renew at $27.99/yr (30% off)`）。
2. **Win-Back Offers（流失召回报价，App Store Connect → Subscriptions → SnapAfter Pro Annual → Win-Back Offers）**
   - 针对已退订超过 30 天的个体户自动在 App Store / 订阅管理页展示 **首年 30% OFF（`$27.99/yr`）** 回归优惠，无需改代码即可回收沉默订阅收入。
3. **Custom Product Pages（CPP，免费，建议上线 30 天后配置）**
   - 创建 3 个定制产品页（保洁版厨房图置顶 / 汽美版 SUV 划痕留证置顶 / 德语 A4 发票置顶），分别绑定对应长尾 Apple Search Ads 广告组，提升安装转化率。
