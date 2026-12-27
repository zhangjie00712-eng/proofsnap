# SnapAfter — 最终上线仅剩 3 步（我能做的已 100% 做好）

我把除了**需要你个人 Apple ID、信用卡付款和双击打开 Xcode**之外的所有工作都做完了。以下是清单对照：

### ✅ 我已经全部帮你做完的部分
- [x] **完整原生 iOS App 代码**（31 个 Swift 文件，SwiftUI + StoreKit 2 + AVFoundation 幽灵叠影 + GPS 水印 + 红圈批注 + Letter/A4 分页 PDF + 账单签字 + 语音转账单 + 5 秒 H.264 滑块 MP4 视频）
- [x] **Apple 审核合规加固**：`PrivacyInfo.xcprivacy` 隐私清单、Paywall 自动续费法律披露 + EULA/隐私链接、Settings 支持/隐私/条款/评分入口、4 国语言权限弹窗说明（`InfoPlist.strings`）
- [x] **4 国语言完整本地化**（`en`、`de`、`es`、`fr` 各 256 个 key 100% 对齐）
- [x] **真实高清对比示例图 + App 图标**（1024×1024 `AppIcon.png` + 厨房油污/汽车精洗两组同角度真实感 Before/After 演示图）
- [x] **20 张可直接上传 App Store 的高清截图**（`AppStore/Screenshots/{en,de,es,fr}/01.png`–`05.png`，全部 `1290×2796` 标准尺寸）
- [x] **现成官网 + 法律支持页**（`docs/index.html` 带可拖动滑块演示与四国语言切换，`privacy.html` / `support.html` / `terms.html`）
- [x] **全套上架与冷启动文案**：[ASO_METADATA.md](ASO_METADATA.md)、[REVIEW_NOTES.md](REVIEW_NOTES.md)、[MARKETING_KIT.md](MARKETING_KIT.md)、[ASC_SUBMISSION_GUIDE.md](ASC_SUBMISSION_GUIDE.md)（4 国语言 IAP 文案 + 税务/15% 抽成清单 + 3 条无出镜短视频脚本 + 首周发布日历）
- [x] **IAP 审核截图 & 营销配图 & SEO**：[IAP_Review_Screenshot.png](IAP_Review_Screenshot.png)（1290×2796）、[reddit_comparison_card.png](MarketingAssets/reddit_comparison_card.png)、`docs/assets/og-image.png`、`sitemap.xml`、`robots.txt`、`og:` / `SoftwareApplication` JSON-LD
- [x] **GitHub 公开仓库 & 免费 HTTPS 官网上线**：[zhangjie00712-eng/proofsnap](https://github.com/zhangjie00712-eng/proofsnap) 与 [GitHub Pages](https://zhangjie00712-eng.github.io/proofsnap/)（`privacy.html` / `support.html` / `terms.html` / `demo.html` 均已 HTTP 200 在线）
- [x] **一键自检脚本**（`scripts/verify_all.sh`）与 Git 本地仓库同步

---

### 👉 最后只需你亲自完成这 2 步（把苹果账号注册放在最后一步没问题！）

#### ~~第 1 步：免费把 `docs/` 静态页上线~~（✅ 已完成！）
- 官网：`https://zhangjie00712-eng.github.io/proofsnap/`
- 隐私政策：`https://zhangjie00712-eng.github.io/proofsnap/privacy.html`
- 技术支持：`https://zhangjie00712-eng.github.io/proofsnap/support.html`
- `DesignSystem.swift`、`privacy.html`、`support.html`、`PRIVACY_POLICY.md` 已全部替换为你确认的 `zhangjie00712-eng` 与 `zhangjie00712@gmail.com`。

#### 第 2 步：Xcode 26.5 已就绪，真机免费跑通（不需要 \$99 开发者账号！）
1. **Xcode 26.5**（Build `17F42`）与 `iOS 26.5` 模拟器已安装并完成零警告编译验证。
2. 双击打开 [ProofSnap.xcodeproj](../ProofSnap.xcodeproj)，按 **⌘R** 在模拟器或用数据线连你自己的 iPhone 免费运行体验（点 **Try Sample Job** 即可秒看两组真实高清对比图、PDF 报告和滑块视频）。
3. 可以在终端运行 `bash scripts/verify_all.sh`（装完 Xcode 后它还会自动执行真 `xcodebuild` 构建校验）。

#### 第 3 步：确认满意后，最后一步注册 \$99 苹果账号 & 提交上架
1. 访问 `https://developer.apple.com/programs/`，用本人身份证 + 支持外币的信用卡支付 **\$99/年** 注册个人开发者账号。
2. 在 App Store Connect 中：
   - 绑定国内支持 SWIFT 美元电汇的储蓄卡（招行/建行/工行），填 `W-8BEN` 税表，申请 **Small Business Program**（抽成降到 **15%**）。
   - 使用专属 Bundle ID `io.github.zhangjie00712.snapafter`（已设为仅支持 iPhone，无需上传 iPad 截图）。
   - 创建 3 个与代码完全一致的内购商品：
     - `io.github.zhangjie00712.snapafter.pro.annual`（\$39.99/年，加 7 天免费试用）
     - `io.github.zhangjie00712.snapafter.pro.monthly`（\$6.99/月）
     - `io.github.zhangjie00712.snapafter.pro.lifetime`（\$69.99 非消耗型买断）
   - 复制 [ASO_METADATA.md](ASO_METADATA.md) 填入 4 国语言文案，拖入 `AppStore/Screenshots/` 对应语言的 5 张截图。
   - 复制 [REVIEW_NOTES.md](REVIEW_NOTES.md) 填入审核备注，填入第 1 步的隐私政策与支持网址。
3. Xcode 选 `Any iOS Device` → `Product → Archive` → `Distribute App` 上传提审，等待苹果审核通过即可全球收美金！
