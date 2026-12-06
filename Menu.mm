#import "Menu.h"
#import "Core.h"

@interface PassView : UIView @end
@implementation PassView
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e {
    UIView *v = [super hitTest:p withEvent:e];
    return v == self ? nil : v;
}
@end

@interface PassVC : UIViewController @end
@implementation PassVC
- (void)loadView { self.view = [[PassView alloc] initWithFrame:[UIScreen mainScreen].bounds]; }
@end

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
@end

@implementation Menu

static UIWindow *W;
static UIButton *orb;
static UIView *panel;
static UIScrollView *content;
static UILabel *title;
static CGFloat Y;

+ (void)show {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (W) return;
        W = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
        W.windowLevel = UIWindowLevelAlert + 200;
        W.backgroundColor = UIColor.clearColor;
        W.rootViewController = [PassVC new];
        W.hidden = NO;

        orb = [UIButton buttonWithType:UIButtonTypeCustom];
        orb.frame = CGRectMake(W.bounds.size.width - 68, 140, 52, 52);
        orb.layer.cornerRadius = 26;
        orb.layer.shadowColor = [UIColor colorWithRed:.2 green:.6 blue:1 alpha:1].CGColor;
        orb.layer.shadowOpacity = .8;
        orb.layer.shadowRadius = 10;
        CAGradientLayer *g = [CAGradientLayer layer];
        g.frame = orb.bounds; g.cornerRadius = 26;
        g.colors = @[(id)[UIColor colorWithRed:.12 green:.45 blue:1 alpha:1].CGColor,
                     (id)[UIColor colorWithRed:.55 green:.2 blue:1 alpha:1].CGColor];
        [orb.layer addSublayer:g];
        [orb setTitle:@"⚡" forState:UIControlStateNormal];
        orb.titleLabel.font = [UIFont systemFontOfSize:24];
        [orb addTarget:self action:@selector(open) forControlEvents:UIControlEventTouchUpInside];
        [W addSubview:orb];

        UIPanGestureRecognizer *p = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)];
        [orb addGestureRecognizer:p];

        [self build];
        [W addSubview:panel];
        panel.hidden = YES;
    });
}

+ (void)drag:(UIPanGestureRecognizer*)g {
    CGPoint t = [g translationInView:W];
    orb.center = CGPointMake(orb.center.x + t.x, orb.center.y + t.y);
    [g setTranslation:CGPointZero inView:W];
    panel.center = orb.center;
}

+ (void)open { panel.hidden = NO; [self tab:0]; }
+ (void)backTap { [self tab:0]; }
+ (void)closeTap { panel.hidden = YES; }

+ (void)build {
    panel = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 288, 430)];
    panel.center = orb.center;
    panel.layer.cornerRadius = 22;
    panel.layer.borderWidth = 1;
    panel.layer.borderColor = [UIColor colorWithWhite:1 alpha:.16].CGColor;
    panel.clipsToBounds = YES;

    UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];
    blur.frame = panel.bounds;
    [panel addSubview:blur];

    UIView *head = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 288, 52)];
    [panel addSubview:head];
    UIPanGestureRecognizer *hp = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)];
    [head addGestureRecognizer:hp];

    title = [[UILabel alloc] initWithFrame:CGRectMake(16, 8, 200, 20)];
    title.text = @"BUILD NOW";
    title.textColor = UIColor.whiteColor;
    title.font = [UIFont systemFontOfSize:14 weight:UIFontWeightHeavy];
    [head addSubview:title];
    UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(16, 26, 200, 14)];
    sub.text = @"Venice Engine • v1.0";
    sub.textColor = [UIColor colorWithWhite:1 alpha:.45];
    sub.font = [UIFont systemFontOfSize:9 weight:UIFontWeightMedium];
    [head addSubview:sub];

    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    back.frame = CGRectMake(224, 10, 32, 32);
    [back setImage:[UIImage systemImageNamed:@"chevron.left"] forState:UIControlStateNormal];
    back.tintColor = UIColor.whiteColor;
    back.backgroundColor = [UIColor colorWithWhite:1 alpha:.12];
    back.layer.cornerRadius = 16;
    [back addTarget:self action:@selector(backTap) forControlEvents:UIControlEventTouchUpInside];
    [head addSubview:back];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(258, 10, 24, 32);
    [close setTitle:@"✕" forState:UIControlStateNormal];
    close.tintColor = [UIColor colorWithWhite:1 alpha:.6];
    close.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
    [close addTarget:self action:@selector(closeTap) forControlEvents:UIControlEventTouchUpInside];
    [head addSubview:close];

    content = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 52, 288, 378)];
    content.showsVerticalScrollIndicator = NO;
    [panel addSubview:content];
}

static void section(NSString *t) {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(16, Y, 256, 14)];
    l.text = [t uppercaseString];
    l.textColor = [UIColor colorWithRed:.45 green:.72 blue:1 alpha:1];
    l.font = [UIFont systemFontOfSize:9 weight:UIFontWeightHeavy];
    [content addSubview:l];
    Y += 20;
}

static void row(NSString *t, NSString *s, bool *flag, void (^side)(BOOL)) {
    UIView *r = [[UIView alloc] initWithFrame:CGRectMake(10, Y, 268, 44)];
    r.backgroundColor = [UIColor colorWithWhite:1 alpha:.06];
    r.layer.cornerRadius = 11;
    [content addSubview:r];

    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(12, 7, 190, 16)];
    l.text = t; l.textColor = UIColor.whiteColor;
    l.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [r addSubview:l];

    UILabel *d = [[UILabel alloc] initWithFrame:CGRectMake(12, 23, 190, 13)];
    d.text = s; d.textColor = [UIColor colorWithWhite:1 alpha:.4];
    d.font = [UIFont systemFontOfSize:9];
    [r addSubview:d];

    VSwitch *sw = [[VSwitch alloc] initWithFrame:CGRectMake(212, 9, 44, 26)];
    sw.on = *flag;
    sw.cb = ^(BOOL v) { *flag = v; if (side) side(v); };
    [r addSubview:sw];
    Y += 50;
}

static void slider(NSString *t, float *v, float mn, float mx) {
    UIView *r = [[UIView alloc] initWithFrame:CGRectMake(10, Y, 268, 54)];
    r.backgroundColor = [UIColor colorWithWhite:1 alpha:.06];
    r.layer.cornerRadius = 11;
    [content addSubview:r];
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(12, 6, 200, 16)];
    l.text = t; l.textColor = UIColor.whiteColor;
    l.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    [r addSubview:l];
    UISlider *sl = [[UISlider alloc] initWithFrame:CGRectMake(12, 24, 244, 24)];
    sl.minimumValue = mn; sl.maximumValue = mx; sl.value = *v;
    sl.minimumTrackTintColor = [UIColor colorWithRed:.25 green:.62 blue:1 alpha:1];
    [sl addAction:[UIAction actionWithHandler:^(UIAction *a){ *v = sl.value; }]
      forControlEvents:UIControlEventValueChanged];
    [r addSubview:sl];
    Y += 60;
}

static void button(NSString *t, id target, SEL sel) {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = CGRectMake(10, Y, 268, 38);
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
    content.contentSize = CGSizeMake(288, Y + 20);
}

@end
