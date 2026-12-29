import 'package:flutter/widgets.dart';

/// All user-facing text, in English and Arabic.
class S {
  const S(this.ar);

  final bool ar;

  static S of(BuildContext context) => S(Localizations.localeOf(context).languageCode == 'ar');

  String _t(String en, String arabic) => ar ? arabic : en;

  // App
  String get appName => _t('Badel', 'بدّل');
  String get tagline => _t('Swap what you have for what you need', 'بدّل اللي عندك باللي بتحتاجه');
  String get languageButton => _t('عربي', 'English');
  String get demoBanner => _t('Demo mode · sample data on this phone', 'وضع التجربة · بيانات تجريبية على الهاتف');

  // Welcome
  String get skip => _t('Skip', 'تخطي');
  String get next => _t('Next', 'التالي');
  String get getStarted => _t("Let's start", 'يلا نبدأ');
  String get onb1Title => _t('Swap, don’t buy', 'بدّل بدل ما تشتري');
  String get onb1Body => _t(
    'Things you no longer use can become something you really need, without paying a penny.',
    'الأغراض اللي ما بتستعملها ممكن تصير شي بتحتاجه فعلاً، بدون ما تدفع ولا قرش.',
  );
  String get onb2Title => _t('Post in seconds', 'انشر غرضك بثواني');
  String get onb2Body => _t(
    'Add photos, tell people what you want in return, and your item is live.',
    'أضف صور، اكتب شو بدك مقابله، وغرضك بيصير ظاهر للكل.',
  );
  String get onb3Title => _t('Chat and agree', 'احكي واتفق');
  String get onb3Body => _t(
    'Message the owner privately, agree on the swap and meet up.',
    'راسل صاحب الغرض بشكل خاص، اتفقوا على التبديل والتقوا.',
  );

  // Auth
  String get login => _t('Log in', 'تسجيل الدخول');
  String get signup => _t('Create account', 'إنشاء حساب');
  String get welcomeBack => _t('Welcome back 👋', 'أهلاً من جديد 👋');
  String get loginSubtitle =>
      _t('Log in to post items and chat with people.', 'سجّل دخولك عشان تنشر أغراضك وتحكي مع الناس.');
  String get joinTitle => _t('Join Badel ✨', 'انضم لبدّل ✨');
  String get joinSubtitle => _t('It’s free and takes less than a minute.', 'مجاني وما بياخد أكثر من دقيقة.');
  String get fullName => _t('Full name', 'الاسم الكامل');
  String get email => _t('Email', 'البريد الإلكتروني');
  String get password => _t('Password', 'كلمة المرور');
  String get city => _t('City', 'المدينة');
  String get forgotPassword => _t('Forgot password?', 'نسيت كلمة المرور؟');
  String get noAccount => _t('New to Badel?', 'جديد على بدّل؟');
  String get haveAccount => _t('Already have an account?', 'عندك حساب؟');
  String get resetSent =>
      _t('We sent you a link to reset your password.', 'بعتنالك رابط لتغيير كلمة المرور على إيميلك.');
  String get enterEmailFirst => _t('Type your email first.', 'اكتب إيميلك أولاً.');
  String get confirmEmailSent => _t(
    'Account created! Open the link we emailed you, then log in.',
    'تم إنشاء الحساب! افتح الرابط اللي وصلك على الإيميل، وبعدين سجّل دخول.',
  );
  String get loginRequiredTitle => _t('Log in first', 'سجّل دخولك أولاً');
  String get loginRequiredBody =>
      _t('You need an account to post, save and chat.', 'بتحتاج حساب عشان تنشر وتحفظ وتراسل.');
  String get browseAsGuest => _t('Browse as guest', 'تصفح كزائر');
  String get terms => _t(
    'By continuing you agree to swap respectfully and post only things you own.',
    'بالمتابعة بتوافق إنك تبدّل باحترام وتنشر بس أغراض بتملكها.',
  );

  // Validation
  String get required => _t('Required', 'مطلوب');
  String get badEmail => _t('Enter a valid email', 'اكتب إيميل صحيح');
  String get shortPassword => _t('At least 6 characters', '6 أحرف على الأقل');
  String get shortName => _t('Enter your name', 'اكتب اسمك');
  String get chooseCity => _t('Choose your city', 'اختار مدينتك');

  // Errors
  String error(String code) => switch (code) {
    'invalid_login' => _t('Wrong email or password.', 'الإيميل أو كلمة المرور غلط.'),
    'email_taken' => _t('This email already has an account.', 'هاد الإيميل إله حساب من قبل.'),
    'weak_password' => _t('Choose a stronger password (6+ characters).', 'اختار كلمة مرور أقوى (6 أحرف أو أكثر).'),
    'same_password' => _t(
      'This is already your password. Choose a different one.',
      'هاي كلمة مرورك الحالية. اختار وحدة ثانية.',
    ),
    'reset_expired' => _t('This took too long. Go back and ask for a new code.', 'طوّلت شوي. ارجع واطلب كود جديد.'),
    'network' => _t('No internet connection. Try again.', 'ما في اتصال بالإنترنت. جرّب كمان مرة.'),
    'confirm_email' => _t('Confirm your email first (check your inbox).', 'أكّد إيميلك أولاً (شوف بريدك).'),
    'not_signed_in' => _t('Please log in first.', 'سجّل دخولك أولاً.'),
    'bad_code' => _t(
      'That code is wrong or has expired. Use the code from the newest email.',
      'الكود غلط أو انتهى. استعمل الكود من آخر إيميل وصلك.',
    ),
    'blocked' => _t('You can’t message this person.', 'ما بتقدر تراسل هالشخص.'),
    'rate_limit' => _t(
      'Too many attempts right now. Wait a few minutes and try again.',
      'محاولات كثيرة هلأ. استنى كم دقيقة وجرّب كمان مرة.',
    ),
    _ => _t('Something went wrong. Try again.', 'صار خطأ. جرّب كمان مرة.'),
  };
  String get verifyTitle => _t('Check your email', 'شوف إيميلك');
  String get resetBody => _t(
    'If this email has a Badel account, we sent a 6-digit code to',
    'إذا هالإيميل إله حساب ببدّل، بعتنالك كود من 6 أرقام على',
  );
  String get verifyBody => _t('We sent a 6-digit code to', 'بعتنالك كود من 6 أرقام على');
  String get resetTitle => _t('Reset your password', 'تغيير كلمة المرور');
  String get newPasswordTitle => _t('Choose a new password', 'اختار كلمة مرور جديدة');
  String get newPasswordBody =>
      _t('Your code is correct. Use 6 characters or more.', 'الكود صحيح. اكتب 6 أحرف أو أكثر.');
  String get newPassword => _t('New password', 'كلمة المرور الجديدة');
  String get saveNewPassword => _t('Save new password', 'احفظ كلمة المرور الجديدة');
  String get passwordChanged => _t('Password changed. You’re logged in.', 'تغيّرت كلمة المرور وسجّلت دخولك.');
  String get verifyButton => _t('Confirm', 'تأكيد');
  String get pasteCode => _t('Paste code', 'الصق الكود');
  String get noCodeCopied =>
      _t('No 6-digit code copied. Copy it from the email first.', 'ما في كود من 6 أرقام منسوخ. انسخه من الإيميل أول.');
  String get noCode => _t("Didn't get the code?", 'ما وصلك الكود؟');
  String get resendCode => _t('Send a new code', 'ابعت كود جديد');
  String resendIn(int s) => _t('Send a new code in ${s}s', 'ابعت كود جديد بعد $s ث');
  String get codeResent => _t('A new code is on its way', 'بعتنالك كود جديد');
  String get checkSpam => _t(
    'Can’t find it? Check your Spam or Promotions folder.',
    'مش لاقيه؟ شوف مجلد الرسائل المزعجة (Spam) أو العروض.',
  );
  String get retry => _t('Try again', 'حاول مرة ثانية');

  // Navigation
  String get navHome => _t('Home', 'الرئيسية');
  String get navSaved => _t('Saved', 'المحفوظة');
  String get navPost => _t('Post', 'انشر');
  String get navChats => _t('Chats', 'الرسائل');
  String get navProfile => _t('Profile', 'حسابي');

  // Home
  String hello(String name) => _t('Hi $name 👋', 'أهلاً $name 👋');
  String greeting(String name) {
    final h = DateTime.now().hour;
    final morning = h >= 4 && h < 12;
    final who = name.isEmpty ? '' : (ar ? '، $name' : ', $name');
    return morning ? _t('Good morning$who ☀️', 'صباح الخير$who ☀️') : _t('Good evening$who 🌙', 'مساء الخير$who 🌙');
  }

  String get helloGuest => _t('Hi there 👋', 'أهلاً وسهلاً 👋');
  String get homeSub => _t(
    'One thing for another, with people in your country, without money.',
    'غرض مقابل غرض، مع ناس من بلدك، وبدون فلوس.',
  );
  String get ideasTitle => _t('Swap ideas', 'أفكار للتبديل');
  String get ideasBody => _t('Not sure what to post? Start with one of these.', 'مش عارف شو تنشر؟ ابدأ بوحدة من هدول.');
  String get ideaPhone => _t('Your old phone for a laptop', 'تلفونك القديم مقابل لابتوب');
  String get ideaBooks => _t('Books you finished for a game', 'كتب خلّصتها مقابل لعبة');
  String get ideaBike => _t('A bike for sports gear', 'بسكليت مقابل عدّة رياضة');
  String get ideaSofa => _t('A sofa for a washing machine', 'كنباية مقابل غسالة');
  String get ideaCamera => _t('A camera for a tablet', 'كاميرا مقابل تابلت');
  String get ideaGuitar => _t('A guitar for a watch', 'جيتار مقابل ساعة');
  String get addTileTitle => _t('Your item here', 'غرضك هون');
  String get addTileBody => _t('Post something you don’t use.', 'انشر إشي ما بتستعمله.');
  String get howTitle => _t('How swapping works', 'كيف بتبدّل');
  String get howPost => _t('Post what you have', 'انشر اللي عندك');
  String get howPostBody => _t('Add photos and say what you want for it.', 'حط صور واكتب شو بدّك مقابله.');
  String get howMatch => _t('Agree in the chat', 'اتفقوا بالمحادثة');
  String get howMatchBody => _t('Message the owner without sharing your number.', 'راسل صاحب الغرض بدون ما تعطي رقمك.');
  String get howMeet => _t('Meet and swap', 'التقوا وبدّلوا');
  String get howMeetBody => _t('Pick a public place and check the item first.', 'اختاروا مكان عام وافحص الغرض قبل.');
  String get savedSub => _t('Everything you liked, in one place.', 'كل اللي عجبك بمكان واحد.');
  String get pickChat => _t('Pick a chat', 'اختار محادثة');
  String get pickChatBody => _t('Your messages will show here.', 'رسائلك رح تطلع هون.');
  String get preview => _t('How your post will look', 'هيك رح يطلع منشورك');
  String get homeHeadline => _t('What do you want to swap today?', 'شو حابب تبدّل اليوم؟');
  String get searchHint => _t('Search phones, books, toys…', 'ابحث عن هواتف، كتب، ألعاب…');
  String get categoriesTitle => _t('Categories', 'الأقسام');
  String get all => _t('All', 'الكل');
  String get adjustPhoto => _t('Adjust photo', 'ضبط الصورة');
  String get adjustHint => _t(
    'Pinch to zoom and drag to move. The whole photo fits if you don’t zoom.',
    'كبّر بإصبعين واسحب لتحرّك الصورة. إذا ما كبّرت، الصورة كلها بتبين.',
  );
  String get usePhoto => _t('Use photo', 'استخدم الصورة');
  String get similarItems => _t('Similar items', 'أغراض مشابهة');
  String get exitTitle => _t('Leave Badel?', 'بدك تطلع من بدّل؟');
  String get exitBody => _t(
    'Are you sure you want to close the app? New swaps are waiting for you.',
    'متأكد إنك بدك تسكّر التطبيق؟ في تبديلات جديدة بتستناك.',
  );
  String get exitStay => _t('Stay', 'لا، خليني');
  String get exitLeave => _t('Yes, close the app', 'آه، سكّر التطبيق');
  String get block => _t('Block', 'حظر');
  String get unblock => _t('Unblock', 'إلغاء الحظر');
  String blockTitle(String name) => _t('Block $name?', 'حظر $name؟');
  String get blockBody => _t(
    'You won’t see their items or chats, and you can’t message each other. You can undo this from your profile.',
    'ما رح تشوف أغراضه ولا محادثاته، وما رح تقدروا تراسلوا بعض. بتقدر تلغي الحظر من حسابك.',
  );
  String get blockedDone => _t('Blocked', 'تم الحظر');
  String get unblockedDone => _t('Unblocked', 'تم إلغاء الحظر');
  String get blockedUsers => _t('Blocked people', 'المستخدمين المحظورين');
  String get noBlocked => _t('You haven’t blocked anyone', 'ما حظرت حدا');
  String get youBlockedThem => _t('You blocked this person', 'إنت حاظر هالشخص');
  String get blockOwner => _t('Block the owner', 'حظر صاحب الغرض');
  String get privacyPolicy => _t('Privacy policy', 'سياسة الخصوصية');
  String get tapToZoom => _t('Tap to zoom', 'اضغط للتكبير');
  String get seeAll => _t('See all', 'عرض الكل');
  String get latest => _t('Latest items', 'أحدث الأغراض');
  String get results => _t('Results', 'النتائج');
  String itemsCount(int n) => ar ? '$n غرض' : '$n item${n == 1 ? '' : 's'}';
  String get nothingFound => _t('Nothing found', 'ما لقينا إشي');
  String get nothingFoundBody => _t('Try another word or clear the filters.', 'جرّب كلمة ثانية أو امسح الفلاتر.');
  String get clearFilters => _t('Clear filters', 'مسح الفلاتر');
  String get emptyFeed => _t('No items yet', 'لسا ما في أغراض');
  String get emptyFeedBody => _t('Be the first to post something to swap!', 'كن أول واحد ينشر غرض للتبديل!');
  String get postBanner => _t('Got something you don’t use?', 'عندك غرض ما بتستعمله؟');
  String get postBannerBody => _t('Post it and swap it for something useful.', 'انشره وبدّله بشي بيفيدك.');
  String get postNow => _t('Post now', 'انشر الآن');

  // Filters
  String get filters => _t('Filters', 'الفلاتر');
  String get category => _t('Category', 'القسم');
  String get condition => _t('Condition', 'الحالة');
  String get anyCity => _t('All cities', 'كل المدن');

  // Countries and cities
  String get country => _t('Country', 'البلد');
  String get yourCountry => _t('Your country', 'بلدك');
  String get chooseCountry => _t('Choose your country', 'اختار بلدك');
  String get searchCountry => _t('Search countries…', 'ابحث عن بلد…');
  String get searchCity => _t('Search cities…', 'ابحث عن مدينة…');
  String get noMatches => _t('Nothing matches your search', 'ما في نتائج مطابقة');
  String get countryNote => _t('You see and post items in this country only.', 'بتشوف وبتنشر أغراض هالبلد بس.');
  String countryChanged(String name) => _t('Now showing items in $name', 'صرت تشوف أغراض $name');
  String itemsIn(String name) => _t('Swaps in $name', 'تبديلات في $name');
  String get apply => _t('Show results', 'اعرض النتائج');
  String get reset => _t('Reset', 'إعادة ضبط');

  // Item
  String get offers => _t('Offers', 'بيعرض');
  String get nextPhoto => _t('Next photo', 'الصورة التالية');
  String get previousPhoto => _t('Previous photo', 'الصورة السابقة');
  String get wantsInReturn => _t('Wants in return', 'بدّه مقابله');
  String get description => _t('Description', 'الوصف');
  String get details => _t('Details', 'التفاصيل');
  String get postedBy => _t('Posted by', 'صاحب الغرض');
  String get messageOwner => _t('Message owner', 'راسل صاحب الغرض');
  String get offerSwap => _t('Offer a swap', 'اعرض تبديل');
  String get yourItem => _t('This is your item', 'هاد غرضك');
  String get edit => _t('Edit', 'تعديل');
  String get delete => _t('Delete', 'حذف');
  String get share => _t('Share', 'مشاركة');
  String get report => _t('Report', 'إبلاغ');
  String get save => _t('Save', 'حفظ');
  String get saved => _t('Saved', 'محفوظ');
  String get exchanged => _t('Exchanged', 'تم التبديل');
  String get markExchanged => _t('Mark as exchanged', 'تم التبديل');
  String get markActive => _t('Make it available again', 'رجّعه متاح');
  String get exchangedNote => _t('This item was already exchanged.', 'هاد الغرض تم تبديله.');
  String get deleteItemTitle => _t('Delete this item?', 'حذف هاد الغرض؟');
  String get deleteItemBody =>
      _t('It will disappear for everyone. This can’t be undone.', 'رح يختفي عند الكل، وما بنقدر نرجعه.');
  String get cancel => _t('Cancel', 'إلغاء');
  String get itemDeleted => _t('Item deleted', 'تم حذف الغرض');
  String get itemNotFound => _t('This item is no longer available.', 'هاد الغرض ما عاد متوفر.');
  String get reportTitle => _t('Report this item', 'الإبلاغ عن الغرض');
  String get reportThanks => _t('Thanks! We’ll review it.', 'شكراً! رح نراجعه.');
  List<String> get reportReasons => [
    _t('Fake or misleading', 'وهمي أو مضلل'),
    _t('Not allowed / dangerous', 'ممنوع أو خطير'),
    _t('Asking for money', 'بطلب مصاري'),
    _t('Offensive', 'مسيء'),
    _t('Other', 'سبب آخر'),
  ];
  String shareText(String title, String wants) => ar
      ? 'شوف هاد الغرض على تطبيق بدّل: $title — بدّه مقابله: $wants'
      : 'Check this on Badel: $title — wants in return: $wants';
  String get safetyTip =>
      _t('Meet in a public place and check the item before swapping.', 'التقوا بمكان عام وافحص الغرض قبل التبديل.');
  String get memberSince => _t('Member since', 'عضو منذ');
  String get viewProfile => _t('View profile', 'عرض الملف');

  // Post form
  String get newItem => _t('Post an item', 'انشر غرض');
  String get editItem => _t('Edit item', 'تعديل الغرض');
  String get photos => _t('Photos', 'الصور');
  String photosHint(int max) =>
      _t('Add up to $max photos. The first one is the cover.', 'أضف لحد $max صور. أول صورة هي الغلاف.');
  String get addPhoto => _t('Add photo', 'أضف صورة');
  String get camera => _t('Camera', 'الكاميرا');
  String get gallery => _t('Gallery', 'المعرض');
  String get cover => _t('Cover', 'الغلاف');
  String get title => _t('Title', 'العنوان');
  String get titleHint => _t('e.g. PlayStation 4 with two controllers', 'مثلاً: بلايستيشن 4 مع يدّتين');
  String get descriptionHint =>
      _t('Condition, size, age, anything that helps…', 'الحالة، المقاس، العمر، أي تفاصيل بتساعد…');
  String get wantsHint => _t('e.g. a laptop, books, or open to offers', 'مثلاً: لابتوب، كتب، أو مفتوح للعروض');
  String get publish => _t('Publish', 'انشر الغرض');
  String get saveChanges => _t('Save changes', 'حفظ التعديلات');
  String get published => _t('Your item is live! 🎉', 'غرضك صار منشور! 🎉');
  String get changesSaved => _t('Changes saved', 'تم حفظ التعديلات');
  String get needPhoto => _t('Add at least one photo', 'أضف صورة وحدة على الأقل');
  String get chooseCategory => _t('Choose a category', 'اختار القسم');
  String get chooseCondition => _t('Choose the condition', 'اختار الحالة');
  String get discardTitle => _t('Discard changes?', 'تجاهل التغييرات؟');
  String get discard => _t('Discard', 'تجاهل');
  String get keepEditing => _t('Keep editing', 'كمّل');

  // Saved
  String get savedTitle => _t('Saved items', 'الأغراض المحفوظة');
  String get savedEmpty => _t('Nothing saved yet', 'لسا ما حفظت إشي');
  String get savedEmptyBody =>
      _t('Tap the heart on any item to keep it here.', 'اضغط على القلب بأي غرض عشان يظهر هون.');

  // Chats
  String get chatsTitle => _t('Messages', 'الرسائل');
  String get chatsEmpty => _t('No messages yet', 'لسا ما في رسائل');
  String get chatsEmptyBody => _t(
    'When you message an owner, or someone messages you, it shows up here.',
    'لما تراسل صاحب غرض، أو حدا يراسلك، المحادثة بتظهر هون.',
  );
  String get typeMessage => _t('Write a message…', 'اكتب رسالة…');
  String get seen => _t('Seen', 'تمت القراءة');
  String get sent => _t('Sent', 'تم الإرسال');
  String get today => _t('Today', 'اليوم');
  String get yesterday => _t('Yesterday', 'أمس');
  String get startChat => _t('Say hi and make your offer 👋', 'سلّم واعرض عرضك 👋');
  List<String> get quickReplies => [
    _t('Hi! Is it still available?', 'مرحبا، الغرض لسا متوفر؟'),
    _t('Would you swap it for…', 'بتبدّله مقابل…'),
    _t('Where can we meet?', 'وين ممكن نلتقي؟'),
  ];
  String get aboutItem => _t('About', 'بخصوص');
  String get you => _t('You', 'أنت');
  String get deletedUser => _t('Badel user', 'مستخدم بدّل');

  // Profile
  String get myItems => _t('My items', 'أغراضي');
  String get active => _t('Available', 'متاحة');
  String get done => _t('Swapped', 'تم تبديلها');
  String get editProfile => _t('Edit profile', 'تعديل الملف');
  String get bio => _t('About you', 'نبذة عنك');
  String get bioHint =>
      _t('A few words about you and what you like to swap', 'كلمتين عنك وعن الأشياء اللي بتحب تبدّلها');
  String get phone => _t('Phone (optional)', 'رقم الهاتف (اختياري)');
  String get settings => _t('Settings', 'الإعدادات');
  String get language => _t('Language', 'اللغة');
  String get logout => _t('Log out', 'تسجيل الخروج');
  String get logoutConfirm => _t('Log out of Badel?', 'تسجيل الخروج من بدّل؟');
  String get deleteAccount => _t('Delete account', 'حذف الحساب');
  String get deleteAccountBody =>
      _t('Your account, items and messages will be deleted forever.', 'حسابك وأغراضك ورسائلك رح تنحذف نهائياً.');
  String get noItemsYet => _t('No items here yet', 'ما في أغراض هون لسا');
  String get postFirst => _t('Post your first item', 'انشر أول غرض إلك');
  String get statItems => _t('Items', 'أغراض');
  String get statSwapped => _t('Swapped', 'تبديلات');
  String get statSaved => _t('Saved', 'محفوظة');
  String get about => _t('About Badel', 'عن بدّل');
  String get version => _t('Version', 'الإصدار');
  String get profileSaved => _t('Profile updated', 'تم تحديث الملف');
  String get changePhoto => _t('Change photo', 'تغيير الصورة');
  String get callOrWhatsapp => _t('WhatsApp', 'واتساب');

  // Time
  String timeAgo(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return _t('just now', 'الآن');
    if (d.inMinutes < 60) return ar ? 'قبل ${d.inMinutes} د' : '${d.inMinutes}m ago';
    if (d.inHours < 24) return ar ? 'قبل ${d.inHours} س' : '${d.inHours}h ago';
    if (d.inDays < 7) return ar ? 'قبل ${d.inDays} يوم' : '${d.inDays}d ago';
    return shortDate(t);
  }

  String shortDate(DateTime t) {
    const enMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const arMonths = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    return ar ? '${t.day} ${arMonths[t.month - 1]} ${t.year}' : '${enMonths[t.month - 1]} ${t.day}, ${t.year}';
  }

  String monthYear(DateTime t) {
    const enMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const arMonths = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    return ar ? '${arMonths[t.month - 1]} ${t.year}' : '${enMonths[t.month - 1]} ${t.year}';
  }

  String clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    final am = t.hour < 12;
    return ar ? '$h:$m ${am ? 'ص' : 'م'}' : '$h:$m ${am ? 'AM' : 'PM'}';
  }
}
