#import "Menu.h"
#import "Core.h"

@interface VSwitch : UIControl
@property (nonatomic) BOOL on;
@property (nonatomic, copy) void (^cb)(BOOL);
@end

@implementation VSwitch {
    UIView *_knob;
}
- (instancetype)init {
    if ((self = [super initWithFrame:CGRectMake(0, 0, 44, 26)])) {
        self.backgroundColor = [UIColor colorWithWhite:1 alpha:0.14];
        self.layer.cornerRadius = 13;
        _knob = [[UIView alloc] initWithFrame:CGRectMake(3, 3, 20, 20)];
        _knob.backgroundColor = UIColor.whiteColor;
        _knob.layer.cornerRadius = 10;
        [self addSubview:_knob];
        [self addTarget:self action:@selector(tap) forControlEvents:UIControlEventTouchUpInside];
    }
    return self;
}
- (void)setOn:(BOOL)on {
    _on = on;
    [UIView animateWithDuration:.2 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        self->_knob.frame = CGRectMake(on ? 21 : 3, 3, 20, 20);
        self.backgroundColor = on ? [UIColor colorWithRed:.24 green:.62 blue:1 alpha:1]
                                 : [UIColor colorWithWhite:1 alpha:0.14];
    } completion:nil];
}
- (void)tap { self.on = !self.on; if (self.cb) self.cb(self.on); }
@end

@interface Menu (P)
+ (void)t1; + (void)t2; + (void)t3; + (void)t4;
+ (void)up; + (void)down;
+ (void)s0; + (void)l0; + (void)s1; + (void)l1; + (void)s2; + (void)l2;
+ (void)tab:(int)t;
+ (void)build;
+ (void)open;
+ (void)backTap;
+ (void)closeTap;
+ (void)drag:(UIPanGestureRecognizer *)g;
+ (void)place;
+ (UIWindow *)keyWin;
@end

@implementation Menu

static UIWindow *host;
static UIButton *orb;
static UIView *panel;
static UIScrollView *content;
static UILabel *title;
static UILabel *status;
static CGFloat Y;

+ (UIWindow *)keyWin {
    UIWindow *w = nil;
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if (![s isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *x in ((UIWindowScene *)s).windows) if (x.isKeyWindow) { w = x; break; }
    }
    if (!w) w = UIApplication.sharedApplication.keyWindow;
    if (!w) w = UIApplication.sharedApplication.windows.firstObject;
    return w;
}

+ (void)status:(NSString *)s { if (status) status.text = s; }

+ (void)show {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (orb) return;
        host = [self keyWin];
        if (!host) return;

        orb = [UIButton buttonWithType:UIButtonTypeCustom];
        orb.frame = CGRectMake(host.bounds.size.width - 66, 150, 50, 50);
        orb.layer.cornerRadius = 25;
        orb.layer.shadowColor = [UIColor colorWithRed:.2 green:.6 blue:1 alpha:1].CGColor;
        orb.layer.shadowOpacity = .9;
        orb.layer.shadowRadius = 9;
        CAGradientLayer *g = [CAGradientLayer layer];
        g.frame = orb.bounds; g.cornerRadius = 25;
        g.colors = @[(id)[UIColor colorWithRed:.12 green:.45 blue:1 alpha:1].CGColor,
                     (id)[UIColor colorWithRed:.55 green:.2 blue:1 alpha:1].CGColor];
        [orb.layer addSublayer:g];
        [orb setTitle:@"⚡" forState:UIControlStateNormal];
        orb.titleLabel.font = [UIFont systemFontOfSize:23];
        [orb addTarget:self action:@selector(open) forControlEvents:UIControlEventTouchUpInside];
        [host addSubview:orb];

        UIPanGestureRecognizer *p = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)];
        [orb addGestureRecognizer:p];

        [self build];
        [host addSubview:panel];
        panel.hidden = YES;
    });
}

+ (void)drag:(UIPanGestureRecognizer*)g {
    CGPoint t = [g translationInView:host];
    CGPoint c = CGPointMake(orb.center.x + t.x, orb.center.y + t.y);
    c.x = MAX(34, MIN(c.x, host.bounds.size.width - 34));
    c.y = MAX(70, MIN(c.y, host.bounds.size.height - 70));
    orb.center = c;
    [g setTranslation:CGPointZero inView:host];
    [self place];
}

+ (void)place {
    if (panel.hidden) return;
    CGFloat w = panel.bounds.size.width, h = panel.bounds.size.height;
    CGFloat x = orb.center.x - w / 2;
    CGFloat y = orb.center.y - 30;
    x = MAX(8, MIN(x, host.bounds.size.width - w - 8));
    y = MAX(54, MIN(y, host.bounds.size.height - h - 30));
    panel.frame = CGRectMake(x, y, w, h);
}

+ (void)open { panel.hidden = NO; [self tab:0]; [self place]; }
+ (void)backTap { [self tab:0]; }
+ (void)closeTap { panel.hidden = YES; }

+ (void)build {
    panel = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 270, 420)];
    panel.layer.cornerRadius = 20;
    panel.layer.borderWidth = 1;
    panel.layer.borderColor = [UIColor colorWithWhite:1 alpha:.16].CGColor;
    panel.clipsToBounds = YES;

    UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];
    blur.frame = panel.bounds;
    [panel addSubview:blur];

    UIView *head = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 270, 52)];
    [panel addSubview:head];
    [head addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)]];

    title = [[UILabel alloc] initWithFrame:CGRectMake(14, 8, 150, 20)];
    title.text = @"BUILD NOW";
    title.textColor = UIColor.whiteColor;
    title.font = [UIFont systemFontOfSize:13 weight:UIFontWeightHeavy];
    [head addSubview:title];
    UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(14, 26, 150, 14)];
    sub.text = @"Venice Engine • v1.2";
    sub.textColor = [UIColor colorWithWhite:1 alpha:.45];
    sub.font = [UIFont systemFontOfSize:9 weight:UIFontWeightMedium];
    [head addSubview:sub];

    status = [[UILabel alloc] initWithFrame:CGRectMake(14, 39, 165, 11)];
    status.textColor = [UIColor colorWithRed:1 green:.65 blue:.2 alpha:1];
    status.font = [UIFont systemFontOfSize:8 weight:UIFontWeightBold];
    [head addSubview:status];

    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    back.frame = CGRectMake(192, 10, 34, 32);
    [back setImage:[UIImage systemImageNamed:@"chevron.backward"] forState:UIControlStateNormal];
    back.tintColor = UIColor.whiteColor;
    back.backgroundColor = [UIColor colorWithWhite:1 alpha:.14];
    back.layer.cornerRadius = 16;
    [back addTarget:self action:@selector(backTap) forControlEvents:UIControlEventTouchUpInside];
    [head addSubview:back];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(230, 10, 32, 32);
    [close setTitle:@"✕" forState:UIControlStateNormal];
    close.tintColor = [UIColor colorWithWhite:1 alpha:.7];
    close.backgroundColor = [UIColor colorWithWhite:1 alpha:.08];
    close.layer.cornerRadius = 16;
    close.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
    [close addTarget:self action:@selector(closeTap) forControlEvents:UIControlEventTouchUpInside];
    [head addSubview:close];

    content = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 52, 270, 368)];
    content.showsVerticalScrollIndicator = NO;
    [panel addSubview:content];
}

static void section(NSString *t) {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(14, Y, 242, 14)];
    l.text = [t uppercaseString];
    l.textColor = [UIColor colorWithRed:.45 green:.72 blue:1 alpha:1];
    l.font = [UIFont systemFontOfSize:9 weight:UIFontWeightHeavy];
    [content addSubview:l];
    Y += 20;
}

static void row(NSString *t, NSString *s, bool *flag, void (^side)(BOOL)) {
    UIView *r = [[UIView alloc] initWithFrame:CGRectMake(8, Y, 254, 44)];
    r.backgroundColor = [UIColor colorWithWhite:1 alpha:.07];
    r.layer.cornerRadius = 11;
    [content addSubview:r];

    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(11, 7, 175, 16)];
    l.text = t; l.textColor = UIColor.whiteColor;
    l.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [r addSubview:l];

    UILabel *d = [[UILabel alloc] initWithFrame:CGRectMake(11, 23, 175, 13)];
    d.text = s; d.textColor = [UIColor colorWithWhite:1 alpha:.4];
    d.font = [UIFont systemFontOfSize:9];
    [r addSubview:d];

    VSwitch *sw = [[VSwitch alloc] initWithFrame:CGRectMake(200, 9, 44, 26)];
    sw.on = *flag;
    sw.cb = ^(BOOL v) { *flag = v; if (side) side(v); };
    [r addSubview:sw];
    Y += 50;
}

static void slider(NSString *t, float *v, float mn, float mx) {
    UIView *r = [[UIView alloc] initWithFrame:CGRectMake(8, Y, 254, 54)];
    r.backgroundColor = [UIColor colorWithWhite:1 alpha:.07];
    r.layer.cornerRadius = 11;
    [content addSubview:r];
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(11, 6, 190, 16)];
    l.text = t; l.textColor = UIColor.whiteColor;
    l.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    [r addSubview:l];
    UISlider *sl = [[UISlider alloc] initWithFrame:CGRectMake(11, 24, 232, 24)];
    sl.minimumValue = mn; sl.maximumValue = mx; sl.value = *v;
    sl.minimumTrackTintColor = [UIColor colorWithRed:.25 green:.62 blue:1 alpha:1];
    [sl addAction:[UIAction actionWithHandler:^(UIAction *a){ *v = sl.value; }]
      forControlEvents:UIControlEventValueChanged];
    [r addSubview:sl];
    Y += 60;
}

static void button(NSString *t, id target, SEL sel) {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = CGRectMake(8, Y, 254, 38);
    b.backgroundColor = [UIColor colorWithRed:.22 green:.55 blue:1 alpha:.28];
    b.layer.cornerRadius = 11;
    b.layer.borderWidth = 1;
    b.layer.borderColor = [UIColor colorWithRed:.35 green:.68 blue:1 alpha:.5].CGColor;
    [b setTitle:t forState:UIControlStateNormal];
    [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightBold];
    [b addTarget:target action:sel forControlEvents:UIControlEventTouchUpInside];
    [content addSubview:b];
    Y += 44;
}

+ (void)up   { Core_FlyMove(1.6f); }
+ (void)down { Core_FlyMove(-1.6f); }
+ (void)s0 { Core_SaveSlot(0); }
+ (void)l0 { Core_LoadSlot(0); }
+ (void)s1 { Core_SaveSlot(1); }
+ (void)l1 { Core_LoadSlot(1); }
+ (void)s2 { Core_SaveSlot(2); }
+ (void)l2 { Core_LoadSlot(2); }
+ (void)t1 { [self tab:1]; }
+ (void)t2 { [self tab:2]; }
+ (void)t3 { [self tab:3]; }
+ (void)t4 { [self tab:4]; }

+ (void)tab:(int)t {
    for (UIView *v in content.subviews) [v removeFromSuperview];
    Y = 10;

    if (t == 0) {
        section(@"القائمة");
        button(@"حركة  ▸", self, @selector(t1));
        button(@"قتال  ▸", self, @selector(t2));
        button(@"بصريات  ▸", self, @selector(t3));
        button(@"عالم  ▸", self, @selector(t4));
        title.text = @"BUILD NOW";
    } else if (t == 1) {
        section(@"حركة");
        row(@"طيران", @"تثبيت الارتفاع", &gC.fly, ^(BOOL v){ Core_Fly(v); });
        button(@"▲ ارتفاع", self, @selector(up));
        button(@"▼ نزول", self, @selector(down));
        slider(@"سرعة الطيران", &gC.flySpeed, 1, 25);
        row(@"سرعة الجري", @"مضاعف الحركة", &gC.speed, nil);
        slider(@"مقدار السرعة", &gC.speedMul, 1, 10);
        row(@"قفز خارق", @"قوة القفز", &gC.jump, nil);
        slider(@"قوة القفز", &gC.jumpPow, 1, 15);
        row(@"قفز لا نهائي", @"بالهواء", &gC.infJump, nil);
        row(@"اختراق الجدران", @"تعطيل التصادم", &gC.noclip, nil);
        row(@"منع السقوط", @"تثبيت آخر ارتفاع", &gC.antiFall, nil);
        section(@"تنقل");
        button(@"حفظ موقع A", self, @selector(s0));
        button(@"رجوع لموقع A", self, @selector(l0));
        button(@"حفظ موقع B", self, @selector(s1));
        button(@"رجوع لموقع B", self, @selector(l1));
        button(@"حفظ موقع C", self, @selector(s2));
        button(@"رجوع لموقع C", self, @selector(l2));
        title.text = @"حركة";
    } else if (t == 2) {
        section(@"تصويب");
        row(@"ايم بوت", @"توجيه تلقائي", &gC.aimbot, nil);
        row(@"تصويب الرأس", @"ارتفاع الهدف", &gC.head, nil);
        slider(@"مدى التصويب", &gC.aimFov, 5, 120);
        slider(@"نعومة", &gC.aimSmooth, 1, 40);
        row(@"رمي تلقائي", @"فتح النار", &gC.autoFire, nil);
        section(@"سلاح");
        row(@"بدون ارتداد", @"ريكويل صفر", &gC.noRecoil, nil);
        row(@"بدون تشتت", @"سبريد صفر", &gC.noSpread, nil);
        row(@"ذخيرة لا نهائية", @"", &gC.infAmmo, nil);
        row(@"بدون تعبئة", @"تخطي Reload", &gC.noReload, nil);
        slider(@"مضاعف الضرر", &gC.damage, 1, 20);
        slider(@"سرعة الرمي", &gC.fireRate, 1, 10);
        title.text = @"قتال";
    } else if (t == 3) {
        section(@"عرض");
        row(@"ESP صناديق", @"تحديد الأعداء", &gC.esp, nil);
        row(@"أسماء", @"", &gC.espName, nil);
        row(@"مسافة", @"", &gC.espDist, nil);
        row(@"خطوط", @"خط من الأسفل", &gC.espLine, nil);
        row(@"شريط صحة", @"", &gC.espHealth, nil);
        row(@"اختفاء", @"إخفاء جسمك", &gC.invisible, ^(BOOL v){ Core_Invisible(v); });
        section(@"كاميرا");
        slider(@"زاوية الرؤية", &gC.camFov, 60, 130);
        row(@"فتح FOV", @"تطبيق فوري", &gC.camFovOn, nil);
        title.text = @"بصريات";
    } else {
        section(@"عالم");
        row(@"سرعة اللعبة", @"TimeScale", &gC.timeScale, nil);
        slider(@"المقدار", &gC.timeVal, 0.2f, 3.0f);
        row(@"تجميد الوقت", @"", &gC.freeze, nil);
        row(@"صحة لا نهائية", @"God Mode", &gC.godMode, nil);
        row(@"بناء فوري", @"", &gC.instantBuild, nil);
        row(@"مواد لا نهائية", @"", &gC.infMaterial, nil);
        row(@"فتح FPS", @"120 فريم", &gC.fpsUnlock, nil);
        title.text = @"عالم";
    }
    content.contentSize = CGSizeMake(270, Y + 20);
}

@end
