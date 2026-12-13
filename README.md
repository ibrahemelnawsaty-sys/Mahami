# Mahami — مهامي

تطبيق آيفون لإدارة المهام اليومية، مكتوب بـ SwiftUI، بواجهة عربية وإنجليزية.

المشروع بصيغة **Swift Package + `xtool.yml`**، وهي الصيغة التي يبنيها
[`xtool`](https://github.com/xtool-org/xtool) و`simbox dev` على Linux بدون Mac.

## ما الذي يفعله التطبيق

- إضافة المهام وتعديلها وحذفها، مع عنوان وملاحظات وأولوية وتاريخ استحقاق.
- إنجاز المهمة بنقرة أو بالسحب، وحذف المهام المنجزة دفعة واحدة.
- تصفية (الكل / قيد التنفيذ / منجزة) وبحث يتجاهل التشكيل وحالة الأحرف.
- شاشة «نظرة عامة»: نسبة الإنجاز، المتأخر، المستحق اليوم، والتوزيع حسب الأولوية.
- الإعدادات: المظهر (فاتح / داكن / حسب النظام) واللغة (عربي / إنجليزي / حسب النظام) مع اتجاه RTL.
- حفظ تلقائي على الجهاز في ملف JSON داخل مساحة التطبيق.

يتطلب iOS 17 أو أحدث.

## بنية المشروع

```
Mahami/
├── Package.swift               حزمة التطبيق (منتج مكتبة واحد كما يتوقع xtool)
├── xtool.yml                   معرّف التطبيق، Info.plist، الأيقونة
├── Support/
│   ├── Info.plist              مفاتيح تُدمج فوق الافتراضي (الاسم، الإصدار، اللغات)
│   └── AppIcon.png             أيقونة 1024×1024
├── Sources/Mahami/             واجهة SwiftUI
│   ├── MahamiApp.swift         نقطة الدخول
│   ├── Views/                  الشاشات والمكوّنات
│   ├── Support/                الترجمة، الألوان، الإعدادات
│   └── Resources/              ملفات الترجمة ar / en
├── Packages/MahamiCore/        منطق التطبيق بلا أي اعتماد على واجهة
│   ├── Sources/MahamiCore/     النماذج، التخزين، TaskListViewModel
│   └── Tests/MahamiCoreTests/  اختبارات الوحدة (Swift Testing)
├── codemagic.yaml              بديل لـ GitHub Actions: التشغيل على المحاكي
└── .github/
    ├── workflows/ci.yml        الاختبارات، بناء iOS، والتشغيل على المحاكي
    └── scripts/                سكربت المحاكي وبيانات العيّنة للصور
```

المنطق كله في `MahamiCore` ويستورد `Foundation` و`Observation` فقط، فتعمل
اختباراته على Linux و Windows و macOS دون Apple SDK. طبقة الواجهة رقيقة
وتعرض حالة `TaskListViewModel`.

## التشغيل عبر simbox (على Linux x86_64)

إعداد لمرة واحدة، حسب توثيق [simbox](https://github.com/anshpay/simbox):

```bash
git clone https://github.com/anshpay/simbox.git && cd simbox && pip install -e .

simbox engine install --backend x86sim
simbox native setup-xcode --xip /path/to/Xcode.xip
simbox dev setup all --xip /path/to/Xcode.xip
simbox native runtime fetch 24B8117

simbox native create iphone18 --preset iphone-18-pro --gpu auto
simbox native boot iphone18
```

ثم البناء والتشغيل:

```bash
simbox dev build ./Mahami --device iphone18
simbox dev run   ./Mahami --device iphone18
simbox native screenshot iphone18 --out /tmp/mahami.png
```

## الاختبارات

على أي نظام فيه Swift 6:

```bash
swift test --package-path Packages/MahamiCore
```

أو داخل المحاكي عبر simbox:

```bash
simbox dev test ./Mahami/Packages/MahamiCore --device iphone18 --xctest
```

## التشغيل على محاكي آيفون بدون Mac (GitHub Actions)

ملف `.github/workflows/ci.yml` يشغّل عند كل push أو pull request ثلاث مهام:

1. **Core tests**: اختبارات `MahamiCore` على Linux.
2. **iOS build**: الاختبارات نفسها ثم بناء التطبيق لمحاكي iOS بـ Xcode على macOS.
3. **Simulator**: بناء التطبيق بـ `xtool`، تثبيته وتشغيله على محاكي iPhone،
   ثم التقاط صور لكل شاشة بالعربية والإنجليزية وبالمظهرين الفاتح والداكن.
   تفشل المهمة إن لم يبقَ التطبيق يعمل بعد الإقلاع.

بعد انتهاء التشغيل تجد في صفحة الـ run ملفين للتنزيل:

- `simulator-screenshots`: صور الشاشات.
- `Mahami-simulator-app`: نسخة المحاكي من التطبيق (`.app` مضغوطة).

يفترض الملف أن مجلد `Mahami/` هو جذر مستودع Git.

على جهاز Mac يمكن تشغيل الخطوة نفسها محلياً:

```bash
brew install xtool-org/tap/xtool
bash .github/scripts/simulator-screenshots.sh
```

### بديل: Codemagic

إن لم يعمل GitHub Actions (مثلاً بسبب الفوترة في المستودعات الخاصة) فملف
`codemagic.yaml` ينفّذ الخطوات نفسها على جهاز Mac مستضاف. الحساب الشخصي
يمنح 500 دقيقة macOS مجانية شهرياً. لا يبدأ البناء تلقائياً، بل تشغّله بنفسك:

1. سجّل الدخول في [codemagic.io](https://codemagic.io) بحساب GitHub.
2. **Add application** ← GitHub ← ثبّت تطبيق Codemagic على المستودع ← اختر `Mahami`.
3. اختر الفرع `main` ثم **Start new build** وحدد الـ workflow `mahami-simulator`.
4. بعد انتهاء البناء نزّل صور الشاشات و`Mahami-simulator.zip` من قسم Artifacts.

## التخصيص

| ماذا | أين |
| --- | --- |
| معرّف التطبيق `com.example.Mahami` | `xtool.yml` ← `bundleID` |
| الاسم الظاهر تحت الأيقونة ورقم الإصدار | `Support/Info.plist` |
| الأيقونة | `Support/AppIcon.png` (PNG مربّع 1024 بدون شفافية) |
| اللون الأساسي | `Sources/Mahami/Support/Theme.swift` |
| النصوص والترجمة | `Sources/Mahami/Resources/*.lproj/Localizable.strings` |

لإضافة نص جديد: أضف المفتاح في ملفي `ar` و`en` معاً، ثم اعرضه بـ `Text(loc: "المفتاح")`.

## تنبيه حول تراخيص Apple

اتفاقية Xcode و Apple SDK تقصر استخدامهما على أجهزة Apple. البناء والتشغيل
عبر simbox على Linux يقع خارج هذه الشروط، وقد يعرّض حساب المطوّر للخطر عند
النشر. للنشر على App Store استخدم بيئة Mac مرخّصة (جهاز Mac أو خدمة مثل
GitHub Actions macOS أو Xcode Cloud). التفاصيل في
[NOTICE.md](https://github.com/anshpay/simbox/blob/main/NOTICE.md#apple-licensing-risks)
ضمن مستودع simbox.
