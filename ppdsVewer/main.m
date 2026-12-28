
#import <Cocoa/Cocoa.h>
#import <zlib.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#pragma mark - Paper Model

@interface PPDPaper : NSObject

@property NSString *name;
@property CGFloat width;
@property CGFloat height;

@property CGFloat left;
@property CGFloat bottom;
@property CGFloat right;
@property CGFloat top;

@property BOOL hasImageableArea;

@end

@implementation PPDPaper
@end


#pragma mark - Paper Preview

@interface PaperPreviewView : NSView

@property CGFloat paperWidth;
@property CGFloat paperHeight;

@property CGFloat marginLeft;
@property CGFloat marginBottom;
@property CGFloat marginRight;
@property CGFloat marginTop;

@property BOOL hasImageableArea;

@end


@implementation PaperPreviewView

- (void)drawRect:(NSRect)dirtyRect
{
    [super drawRect:dirtyRect];

    [[NSColor controlBackgroundColor] setFill];
    NSRectFill(self.bounds);

    if (self.paperWidth <= 0 || self.paperHeight <= 0) {
        return;
    }

    // 左側に用紙図、右側に寸法・余白情報を表示する
    CGFloat diagramWidth = MIN(190.0, self.bounds.size.width * 0.38);
    CGFloat diagramMargin = 12.0;

    NSRect diagramArea = NSMakeRect(
        diagramMargin,
        diagramMargin,
        diagramWidth - diagramMargin * 2.0,
        self.bounds.size.height - diagramMargin * 2.0
    );

    CGFloat maxPaperWidth = diagramArea.size.width - 12.0;
    CGFloat maxPaperHeight = diagramArea.size.height - 32.0;

    CGFloat scale = MIN(maxPaperWidth / self.paperWidth,
                        maxPaperHeight / self.paperHeight);

    CGFloat paperW = self.paperWidth * scale;
    CGFloat paperH = self.paperHeight * scale;

    NSRect paperRect = NSMakeRect(
        NSMidX(diagramArea) - paperW / 2.0,
        NSMidY(diagramArea) - paperH / 2.0 - 5.0,
        paperW,
        paperH
    );

    // 用紙
    [[NSColor whiteColor] setFill];
    NSRectFill(paperRect);

    [[NSColor secondaryLabelColor] setStroke];

    NSBezierPath *paperPath =
        [NSBezierPath bezierPathWithRect:paperRect];

    paperPath.lineWidth = 1.0;
    [paperPath stroke];

    // 印刷可能領域
    if (self.hasImageableArea) {

        CGFloat left = MAX(0.0, self.marginLeft);
        CGFloat right = MAX(0.0, self.marginRight);
        CGFloat bottom = MAX(0.0, self.marginBottom);
        CGFloat top = MAX(0.0, self.marginTop);

        CGFloat printableW =
            paperW - (left + right) * scale;

        CGFloat printableH =
            paperH - (bottom + top) * scale;

        if (printableW > 0 && printableH > 0) {

            NSRect printableRect = NSMakeRect(
                paperRect.origin.x + left * scale,
                paperRect.origin.y + bottom * scale,
                printableW,
                printableH
            );

            [[NSColor.systemBlueColor colorWithAlphaComponent:0.10] setFill];
            NSRectFill(printableRect);

            NSBezierPath *printablePath =
                [NSBezierPath bezierPathWithRect:printableRect];

            CGFloat dash[] = {4.0, 3.0};

            [[NSColor.systemBlueColor colorWithAlphaComponent:0.75] setStroke];

            printablePath.lineWidth = 1.0;
            [printablePath setLineDash:dash count:2 phase:0.0];
            [printablePath stroke];
        }
    }

    // 表示用の文字属性
    NSDictionary *normalAttributes = @{
        NSFontAttributeName: [NSFont systemFontOfSize:11.0],
        NSForegroundColorAttributeName: [NSColor labelColor]
    };

    NSDictionary *smallAttributes = @{
        NSFontAttributeName: [NSFont systemFontOfSize:10.0],
        NSForegroundColorAttributeName: [NSColor secondaryLabelColor]
    };

    // 用紙幅（図の上）
    CGFloat widthMM = self.paperWidth * 25.4 / 72.0;

    NSString *widthText =
        [NSString stringWithFormat:@"幅 %.1f mm / %.1f pt",
         widthMM, self.paperWidth];

    NSSize widthTextSize = [widthText sizeWithAttributes:smallAttributes];

    [widthText drawAtPoint:NSMakePoint(
        NSMidX(paperRect) - widthTextSize.width / 2.0,
        NSMaxY(paperRect) + 7.0
    ) withAttributes:smallAttributes];

    // 右側の情報欄
    CGFloat infoX = diagramWidth + 8.0;
    CGFloat infoY = NSMaxY(self.bounds) - 20.0;
    CGFloat lineHeight = 19.0;

    NSString *(^mmPt)(CGFloat) = ^NSString *(CGFloat value) {
        return [NSString stringWithFormat:@"%.1f mm / %.1f pt",
                value * 25.4 / 72.0, value];
    };

    [@"用紙サイズ" drawAtPoint:NSMakePoint(infoX, infoY)
                withAttributes:normalAttributes];

    infoY -= lineHeight;

    NSString *heightText =
        [NSString stringWithFormat:@"高さ %@", mmPt(self.paperHeight)];

    [heightText drawAtPoint:NSMakePoint(infoX, infoY)
             withAttributes:smallAttributes];

    infoY -= lineHeight + 5.0;

    [@"余白（mm / pt）" drawAtPoint:NSMakePoint(infoX, infoY)
                     withAttributes:normalAttributes];

    infoY -= lineHeight;

    if (self.hasImageableArea) {

        NSArray<NSString *> *marginTexts = @[
            [NSString stringWithFormat:@"上　%@", mmPt(self.marginTop)],
            [NSString stringWithFormat:@"右　%@", mmPt(self.marginRight)],
            [NSString stringWithFormat:@"下　%@", mmPt(self.marginBottom)],
            [NSString stringWithFormat:@"左　%@", mmPt(self.marginLeft)]
        ];

        for (NSString *text in marginTexts) {
            [text drawAtPoint:NSMakePoint(infoX, infoY)
               withAttributes:smallAttributes];
            infoY -= lineHeight;
        }
    }
    else {
        [@"余白情報なし" drawAtPoint:NSMakePoint(infoX, infoY)
                       withAttributes:smallAttributes];
    }

    // 凡例
    if (self.hasImageableArea) {

        infoY -= lineHeight + 5.0;

        NSRect legendRect = NSMakeRect(infoX, infoY + 2.0, 10.0, 10.0);

        [[NSColor.systemBlueColor colorWithAlphaComponent:0.10] setFill];
        NSRectFill(legendRect);

        NSBezierPath *legendPath =
            [NSBezierPath bezierPathWithRect:legendRect];

        CGFloat dash[] = {3.0, 2.0};

        [[NSColor.systemBlueColor colorWithAlphaComponent:0.75] setStroke];
        [legendPath setLineDash:dash count:2 phase:0.0];
        [legendPath stroke];

        [@"印刷可能領域" drawAtPoint:NSMakePoint(infoX + 16.0, infoY)
                       withAttributes:smallAttributes];
    }
}

@end

#pragma mark - PPD Window

@interface PPDWindow : NSWindow

@property (copy) void (^copyHandler)(void);

@end


@implementation PPDWindow

- (BOOL)performKeyEquivalent:(NSEvent *)event
{
    if ((event.modifierFlags & NSEventModifierFlagCommand) &&
        [event.charactersIgnoringModifiers.lowercaseString isEqualToString:@"c"]) {

        if (self.copyHandler) {
            self.copyHandler();
        }

        return YES;
    }

    return [super performKeyEquivalent:event];
}

@end


#pragma mark - AppDelegate

@interface AppDelegate : NSObject
    <NSApplicationDelegate, NSTableViewDataSource, NSTableViewDelegate>

@property NSWindow *window;

@property NSTableView *ppdTableView;
@property NSTableView *paperTableView;

@property NSScrollView *ppdScrollView;
@property NSScrollView *paperScrollView;

@property PaperPreviewView *previewView;

@property NSMutableArray<NSURL *> *ppdFiles;
@property NSMutableArray<PPDPaper *> *papers;

- (void)copySelectedPaper:(id)sender;
- (void)savePaperList:(id)sender;

- (void)openLocalPPDFolder:(id)sender;
- (void)openUserPPDFolder:(id)sender;
- (void)revealSelectedPPD:(id)sender;

@end


@implementation AppDelegate


#pragma mark - Application

- (void)applicationDidFinishLaunching:(NSNotification *)notification
{
    self.ppdFiles = [NSMutableArray array];
    self.papers = [NSMutableArray array];

    [self createApplicationMenu];

    [self scanPPDFiles];
    [self createWindow];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender
{
    return YES;
}

- (void)createApplicationMenu
{
    NSMenu *mainMenu = [[NSMenu alloc] init];

    NSMenuItem *appMenuItem =
        [[NSMenuItem alloc] init];

    [mainMenu addItem:appMenuItem];

    NSMenu *appMenu =
        [[NSMenu alloc] init];

    NSMenuItem *quitItem =
        [[NSMenuItem alloc]
            initWithTitle:@"PPD Viewer を終了"
                   action:@selector(terminate:)
            keyEquivalent:@"q"];

    quitItem.target = NSApp;

    [appMenu addItem:quitItem];

    appMenuItem.submenu = appMenu;

    NSApp.mainMenu = mainMenu;
}
#pragma mark - File Search

- (void)scanPPDFiles
{
    NSFileManager *fm = [NSFileManager defaultManager];

    NSArray<NSString *> *paths = @[
        @"/private/etc/cups/ppd",

        @"/System/Library/Frameworks/ApplicationServices.framework/Versions/A/Frameworks/PrintCore.framework/Versions/A/Resources/Generic.ppd",

        @"/System/Library/Frameworks/ApplicationServices.framework/Versions/A/Frameworks/PrintCore.framework/Versions/A/Resources/AirPrint.ppd",

        @"/System/Library/Frameworks/ApplicationServices.framework/Versions/A/Frameworks/PrintCore.framework/Versions/A/Resources/GenericPrinter.ppd",

        @"/Library/Printers/PPDs/Contents/Resources",

        [NSHomeDirectory() stringByAppendingPathComponent:
            @"Library/Printers/PPDs/Contents/Resources"]
    ];

    for (NSString *path in paths) {

        BOOL isDirectory = NO;

        if (![fm fileExistsAtPath:path isDirectory:&isDirectory]) {
            continue;
        }

        NSURL *url = [NSURL fileURLWithPath:path];

        if (!isDirectory) {
            [self addPPDFile:url];
            continue;
        }

        NSMutableArray<NSURL *> *found = [NSMutableArray array];

        NSDirectoryEnumerator *enumerator =
            [fm enumeratorAtURL:url
     includingPropertiesForKeys:@[NSURLIsDirectoryKey]
                        options:0
                   errorHandler:^BOOL(NSURL *url, NSError *error) {

            NSLog(@"PPD Search Error: %@ : %@",
                  url.path,
                  error.localizedDescription);

            return YES;
        }];

        for (NSURL *fileURL in enumerator) {

            NSString *name = fileURL.lastPathComponent.lowercaseString;

            if ([name hasSuffix:@".ppd"] ||
                [name hasSuffix:@".ppd.gz"]) {

                [found addObject:fileURL];
            }
        }

        [found sortUsingComparator:^NSComparisonResult(NSURL *a, NSURL *b) {
            return [a.lastPathComponent localizedStandardCompare:
                    b.lastPathComponent];
        }];

        [self.ppdFiles addObjectsFromArray:found];
    }
}

- (void)addPPDFile:(NSURL *)url
{
    NSString *name = url.lastPathComponent.lowercaseString;

    if ([name hasSuffix:@".ppd"] ||
        [name hasSuffix:@".ppd.gz"]) {

        [self.ppdFiles addObject:url];
    }
}


#pragma mark - Read PPD

- (NSString *)readPPD:(NSURL *)url
{
    NSData *data = nil;

    if ([url.path.lowercaseString hasSuffix:@".gz"]) {

        gzFile file = gzopen(url.fileSystemRepresentation, "rb");

        if (!file) {
            return nil;
        }

        NSMutableData *buffer = [NSMutableData data];

        unsigned char temp[32768];
        int length = 0;

        while ((length = gzread(file, temp, sizeof(temp))) > 0) {
            [buffer appendBytes:temp length:length];
        }

        gzclose(file);

        data = buffer;
    }
    else {
        data = [NSData dataWithContentsOfURL:url];
    }

    if (!data) {
        return nil;
    }

    NSString *text =
        [[NSString alloc] initWithData:data
                              encoding:NSUTF8StringEncoding];

    if (!text) {
        text = [[NSString alloc] initWithData:data
                                     encoding:NSISOLatin1StringEncoding];
    }

    return text;
}


#pragma mark - Regex Helper

- (NSArray<NSTextCheckingResult *> *)matches:(NSString *)pattern
                                    inString:(NSString *)string
{
    NSRegularExpression *regex =
        [NSRegularExpression regularExpressionWithPattern:pattern
                                                  options:NSRegularExpressionDotMatchesLineSeparators
                                                    error:nil];

    if (!regex) {
        return @[];
    }

    return [regex matchesInString:string
                          options:0
                            range:NSMakeRange(0, string.length)];
}

- (NSString *)capture:(NSTextCheckingResult *)match
                 index:(NSUInteger)index
             fromString:(NSString *)string
{
    if (index >= match.numberOfRanges) {
        return nil;
    }

    NSRange range = [match rangeAtIndex:index];

    if (range.location == NSNotFound) {
        return nil;
    }

    return [string substringWithRange:range];
}

- (NSArray<NSNumber *> *)numbersInString:(NSString *)string
{
    NSArray *matches =
        [self matches:@"[-+]?[0-9]*\\.?[0-9]+"
             inString:string];

    NSMutableArray *values = [NSMutableArray array];

    for (NSTextCheckingResult *match in matches) {

        NSString *value =
            [self capture:match index:0 fromString:string];

        [values addObject:@(value.doubleValue)];
    }

    return values;
}


#pragma mark - PPD Parsing

- (NSArray<PPDPaper *> *)parsePPD:(NSString *)text
{
    NSMutableDictionary<NSString *, NSArray<NSNumber *> *> *dimensions =
        [NSMutableDictionary dictionary];

    NSMutableDictionary<NSString *, NSArray<NSNumber *> *> *imageable =
        [NSMutableDictionary dictionary];

    NSMutableDictionary<NSString *, NSArray<NSNumber *> *> *pageSizes =
        [NSMutableDictionary dictionary];


    // PaperDimension

    NSArray *dimensionMatches =
        [self matches:@"(?m)^\\*PaperDimension\\s+([^\\s/]+)(?:/[^:]*)?:\\s*\"\\s*([-+]?[0-9.]+)\\s+([-+]?[0-9.]+)"
             inString:text];

    for (NSTextCheckingResult *match in dimensionMatches) {

        NSString *key = [self capture:match index:1 fromString:text];

        CGFloat w = [[self capture:match index:2 fromString:text] doubleValue];
        CGFloat h = [[self capture:match index:3 fromString:text] doubleValue];

        if (w > 0 && h > 0) {
            dimensions[key] = @[@(w), @(h)];
        }
    }


    // ImageableArea

    NSArray *imageMatches =
        [self matches:@"(?m)^\\*ImageableArea\\s+([^\\s/]+)(?:/[^:]*)?:\\s*\"\\s*([-+]?[0-9.]+)\\s+([-+]?[0-9.]+)\\s+([-+]?[0-9.]+)\\s+([-+]?[0-9.]+)"
             inString:text];

    for (NSTextCheckingResult *match in imageMatches) {

        NSString *key = [self capture:match index:1 fromString:text];

        NSMutableArray *values = [NSMutableArray array];

        for (NSUInteger i = 2; i <= 5; i++) {

            NSString *value =
                [self capture:match index:i fromString:text];

            [values addObject:@(value.doubleValue)];
        }

        imageable[key] = values;
    }


    // PageRegion / PageSize 内の PostScript から寸法を取得
    // PaperDimension がない場合の補完用

    NSArray *pageMatches =
        [self matches:@"\\*(?:PageRegion|PageSize)\\s+([^\\s/]+)(?:/[^:]*)?:\\s*\"(.*?)\""
             inString:text];

    for (NSTextCheckingResult *match in pageMatches) {

        NSString *key = [self capture:match index:1 fromString:text];
        NSString *body = [self capture:match index:2 fromString:text];

        NSArray *sizeMatches =
            [self matches:@"/PageSize\\s*\\[\\s*([-+]?[0-9.]+)\\s+([-+]?[0-9.]+)\\s*\\]"
                 inString:body];

        if (sizeMatches.count == 0) {
            continue;
        }

        NSTextCheckingResult *sizeMatch = sizeMatches.firstObject;

        CGFloat w =
            [[self capture:sizeMatch index:1 fromString:body] doubleValue];

        CGFloat h =
            [[self capture:sizeMatch index:2 fromString:body] doubleValue];

        if (w > 0 && h > 0 && !pageSizes[key]) {
            pageSizes[key] = @[@(w), @(h)];
        }
    }


    // 用紙情報を組み立てる

    NSMutableSet<NSString *> *keys =
        [NSMutableSet setWithArray:dimensions.allKeys];

    [keys unionSet:[NSSet setWithArray:pageSizes.allKeys]];

    NSArray<NSString *> *sortedKeys =
        [[keys allObjects] sortedArrayUsingSelector:
            @selector(localizedStandardCompare:)];

    NSMutableArray<PPDPaper *> *result = [NSMutableArray array];

    for (NSString *key in sortedKeys) {

        NSArray<NSNumber *> *size = dimensions[key];

        if (!size) {
            size = pageSizes[key];
        }

        if (size.count < 2) {
            continue;
        }

        CGFloat w = size[0].doubleValue;
        CGFloat h = size[1].doubleValue;

        if (w <= 0 || h <= 0) {
            continue;
        }

        PPDPaper *paper = [[PPDPaper alloc] init];

        paper.name = key;
        paper.width = w;
        paper.height = h;

        NSArray<NSNumber *> *area = imageable[key];

        if (area.count == 4) {

            CGFloat left   = area[0].doubleValue;
            CGFloat bottom = area[1].doubleValue;
            CGFloat right  = area[2].doubleValue;
            CGFloat top    = area[3].doubleValue;

            paper.left   = left;
            paper.bottom = bottom;
            paper.right  = w - right;
            paper.top    = h - top;

            paper.hasImageableArea = YES;
        }

        [result addObject:paper];
    }

    return result;
}


#pragma mark - Window

- (void)createWindow
{
    self.window = [[PPDWindow alloc]
                   initWithContentRect:NSMakeRect(0, 0, 820, 640)
                             styleMask:(NSWindowStyleMaskTitled |
                                        NSWindowStyleMaskClosable |
                                        NSWindowStyleMaskMiniaturizable)
                               backing:NSBackingStoreBuffered
                                 defer:NO];

    self.window.title = @"PPD Viewer";

    self.window.minSize = NSMakeSize(820, 640);
    self.window.maxSize = NSMakeSize(820, 640);

    NSSplitView *splitView =
        [[NSSplitView alloc]
            initWithFrame:NSMakeRect(0, 56, 820, 584)];

    splitView.vertical = YES;
    splitView.dividerStyle = NSSplitViewDividerStyleThin;
    splitView.autoresizingMask =
        NSViewWidthSizable | NSViewHeightSizable;

    NSView *leftView =
        [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 250, 584)];

    NSView *rightView =
        [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 570, 584)];

    [splitView addSubview:leftView];
    [splitView addSubview:rightView];

    [self createPPDListInView:leftView];
    [self createPaperListInView:rightView];
    [self createPreviewInView:rightView];

    [self.window.contentView addSubview:splitView];

    [splitView setPosition:320 ofDividerAtIndex:0];

    NSView *footerView =
        [[NSView alloc]
            initWithFrame:NSMakeRect(0, 0, 820, 56)];

    footerView.autoresizingMask = NSViewWidthSizable;

    NSBox *separator =
        [[NSBox alloc]
            initWithFrame:NSMakeRect(0, 55, 820, 1)];

    separator.boxType = NSBoxSeparator;

    [footerView addSubview:separator];

    NSButton *copyButton =
        [NSButton buttonWithTitle:@"コピー"
                           target:self
                           action:@selector(copySelectedPaper:)];

    copyButton.frame = NSMakeRect(520, 12, 110, 32);

    NSButton *saveButton =
        [NSButton buttonWithTitle:@"テキスト保存"
                           target:self
                           action:@selector(savePaperList:)];

    saveButton.frame = NSMakeRect(640, 12, 150, 32);
    
    // PPDフォルダを開く（ローカル）
    NSButton *localFolderButton =
        [NSButton buttonWithTitle:@"PPDフォルダを開く L"
                           target:self
                           action:@selector(openLocalPPDFolder:)];

    localFolderButton.frame = NSMakeRect(15, 12, 150, 32);


    // PPDフォルダを開く（ユーザー）
    NSButton *userFolderButton =
        [NSButton buttonWithTitle:@"PPDフォルダを開く U"
                           target:self
                           action:@selector(openUserPPDFolder:)];

    userFolderButton.frame = NSMakeRect(170, 12, 150, 32);


    // 選択中のPPDをFinderで表示
    NSButton *revealButton =
        [NSButton buttonWithTitle:@"選択PPD"
                           target:self
                           action:@selector(revealSelectedPPD:)];

    revealButton.frame = NSMakeRect(325, 12, 110, 32);


    [footerView addSubview:localFolderButton];
    [footerView addSubview:userFolderButton];
    [footerView addSubview:revealButton];

    [footerView addSubview:copyButton];
    [footerView addSubview:saveButton];

    [self.window.contentView addSubview:footerView];

    __weak typeof(self) weakSelf = self;
    ((PPDWindow *)self.window).copyHandler = ^{
        [weakSelf copySelectedPaper:nil];
    };

    [self.window center];
    [self.window makeKeyAndOrderFront:nil];
}


#pragma mark - PPD List

- (void)createPPDListInView:(NSView *)parentView
{
    self.ppdScrollView =
        [[NSScrollView alloc] initWithFrame:parentView.bounds];

    self.ppdScrollView.autoresizingMask =
        NSViewWidthSizable | NSViewHeightSizable;

    self.ppdScrollView.hasVerticalScroller = YES;
    self.ppdScrollView.hasHorizontalScroller = NO;
    self.ppdScrollView.autohidesScrollers = YES;

    self.ppdTableView =
        [[NSTableView alloc] initWithFrame:self.ppdScrollView.bounds];

    self.ppdTableView.dataSource = self;
    self.ppdTableView.delegate = self;
    self.ppdTableView.usesAlternatingRowBackgroundColors = YES;
    self.ppdTableView.allowsMultipleSelection = NO;

    NSTableColumn *column =
        [[NSTableColumn alloc] initWithIdentifier:@"PPD"];

    column.title = @"PPD";
    column.width = 300;

    [self.ppdTableView addTableColumn:column];

    self.ppdScrollView.documentView = self.ppdTableView;

    [parentView addSubview:self.ppdScrollView];
}


#pragma mark - Paper List

- (void)createPaperListInView:(NSView *)parentView
{
    NSTextField *title =
        [NSTextField labelWithString:@"用紙サイズ"];

    title.frame = NSMakeRect(10, 634, 300, 20);

    self.paperScrollView =
        [[NSScrollView alloc]
            initWithFrame:NSMakeRect(0, 250, 560, 332)];

    self.paperScrollView.autoresizingMask =
        NSViewWidthSizable;

    self.paperScrollView.hasVerticalScroller = YES;
    self.paperScrollView.hasHorizontalScroller = YES;
    self.paperScrollView.autohidesScrollers = YES;

    self.paperTableView =
        [[NSTableView alloc]
            initWithFrame:NSMakeRect(0, 0, 560, 240)];

    self.paperTableView.dataSource = self;
    self.paperTableView.delegate = self;
    self.paperTableView.usesAlternatingRowBackgroundColors = YES;
    self.paperTableView.allowsMultipleSelection = NO;
    self.paperTableView.rowHeight = 66;

    NSArray *identifiers = @[
        @"Name", @"Direction", @"Size", @"Margins"
    ];

    NSArray *titles = @[
        @"用紙サイズ", @"向き", @"寸法", @"余白（上・右・下・左）"
    ];

    NSArray *widths = @[
        @105, @48, @125, @245
    ];

    for (NSUInteger i = 0; i < identifiers.count; i++) {

        NSTableColumn *column =
            [[NSTableColumn alloc] initWithIdentifier:identifiers[i]];

        column.title = titles[i];
        column.width = [widths[i] doubleValue];

        NSTextFieldCell *cell =
            (NSTextFieldCell *)column.dataCell;

        cell.wraps = YES;
        cell.scrollable = NO;
        cell.lineBreakMode = NSLineBreakByWordWrapping;
        cell.font = [NSFont systemFontOfSize:11];

        [self.paperTableView addTableColumn:column];
    }

    self.paperScrollView.documentView = self.paperTableView;

    [parentView addSubview:self.paperScrollView];
}


#pragma mark - Paper Preview

- (void)createPreviewInView:(NSView *)parentView
{
    NSTextField *title =
        [NSTextField labelWithString:@"用紙イメージ"];

    title.frame = NSMakeRect(10, 240, 300, 20);

    self.previewView =
        [[PaperPreviewView alloc]
            initWithFrame:NSMakeRect(0, 10, 560, 220)];

    self.previewView.autoresizingMask =
        NSViewWidthSizable;

    [parentView addSubview:self.previewView];
}


#pragma mark - Table Data Source

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView
{
    if (tableView == self.ppdTableView) {
        return self.ppdFiles.count;
    }

    return self.papers.count;
}

- (id)tableView:(NSTableView *)tableView
 objectValueForTableColumn:(NSTableColumn *)column
            row:(NSInteger)row
{
    if (tableView == self.ppdTableView) {

        NSURL *url = self.ppdFiles[row];

        NSString *fileName = url.lastPathComponent;
        NSString *parent = url.URLByDeletingLastPathComponent.lastPathComponent;

        return [NSString stringWithFormat:@"%@  [%@]",
                fileName, parent];
    }

    PPDPaper *paper = self.papers[row];

    NSString *identifier = column.identifier;

    CGFloat w = paper.width;
    CGFloat h = paper.height;

    CGFloat mmW = w * 25.4 / 72.0;
    CGFloat mmH = h * 25.4 / 72.0;

    if ([identifier isEqualToString:@"Name"]) {
        return paper.name;
    }

    if ([identifier isEqualToString:@"Direction"]) {
        return w > h ? @"横" : @"縦";
    }

    if ([identifier isEqualToString:@"Size"]) {
        return [NSString stringWithFormat:
            @"%.1f × %.1f pt\n%.1f × %.1f mm",
            w, h, mmW, mmH];
    }

    if ([identifier isEqualToString:@"Margins"]) {

        if (!paper.hasImageableArea) {
            return @"余白情報なし";
        }

        CGFloat top = paper.top;
        CGFloat right = paper.right;
        CGFloat bottom = paper.bottom;
        CGFloat left = paper.left;

        return [NSString stringWithFormat:
            @"上 %.1f pt / %.1f mm\n"
             "右 %.1f pt / %.1f mm\n"
             "下 %.1f pt / %.1f mm\n"
             "左 %.1f pt / %.1f mm",

            top, top * 25.4 / 72.0,
            right, right * 25.4 / 72.0,
            bottom, bottom * 25.4 / 72.0,
            left, left * 25.4 / 72.0];
    }

    return nil;
}


#pragma mark - Table Selection

- (void)tableViewSelectionDidChange:(NSNotification *)notification
{
    NSTableView *tableView = notification.object;

    if (tableView == self.ppdTableView) {

        NSInteger row = self.ppdTableView.selectedRow;

        if (row < 0 || row >= self.ppdFiles.count) {
            return;
        }

        NSURL *url = self.ppdFiles[row];

        NSLog(@"Selected PPD: %@", url.path);

        NSString *text = [self readPPD:url];

        if (!text) {
            self.papers = [NSMutableArray array];
            [self.paperTableView reloadData];
            self.previewView.paperWidth = 0;
            self.previewView.paperHeight = 0;
            [self.previewView setNeedsDisplay:YES];
            return;
        }

        self.papers = [[self parsePPD:text] mutableCopy];

        [self.paperTableView reloadData];

        if (self.papers.count > 0) {
            [self.paperTableView selectRowIndexes:
                [NSIndexSet indexSetWithIndex:0]
                                         byExtendingSelection:NO];

            [self updatePreviewForSelectedPaper];
        }
        else {
            self.previewView.paperWidth = 0;
            self.previewView.paperHeight = 0;
            [self.previewView setNeedsDisplay:YES];
        }

        NSLog(@"Paper count: %lu",
              (unsigned long)self.papers.count);

        return;
    }

    if (tableView == self.paperTableView) {
        [self updatePreviewForSelectedPaper];
    }
}

- (void)updatePreviewForSelectedPaper
{
    NSInteger row = self.paperTableView.selectedRow;

    if (row < 0 || row >= self.papers.count) {
        return;
    }

    PPDPaper *paper = self.papers[row];

    self.previewView.paperWidth = paper.width;
    self.previewView.paperHeight = paper.height;

    self.previewView.hasImageableArea = paper.hasImageableArea;

    self.previewView.marginLeft = paper.left;
    self.previewView.marginBottom = paper.bottom;
    self.previewView.marginRight = paper.right;
    self.previewView.marginTop = paper.top;

    [self.previewView setNeedsDisplay:YES];
}


#pragma mark - PPD Folder Buttons

// ローカルのPPDフォルダを開く
- (void)openLocalPPDFolder:(id)sender
{
    NSString *path =
        @"/Library/Printers/PPDs/Contents/Resources";

    NSURL *url = [NSURL fileURLWithPath:path];

    [[NSWorkspace sharedWorkspace] openURL:url];
}


// ユーザーのPPDフォルダを開く
- (void)openUserPPDFolder:(id)sender
{
    NSString *path =
        [NSHomeDirectory()
            stringByAppendingPathComponent:
                @"Library/Printers/PPDs/Contents/Resources"];

    NSURL *url = [NSURL fileURLWithPath:path];

    [[NSWorkspace sharedWorkspace] openURL:url];
}


// 選択中のPPDをFinderで表示
- (void)revealSelectedPPD:(id)sender
{
    NSInteger row = self.ppdTableView.selectedRow;

    if (row < 0 || row >= self.ppdFiles.count) {
        return;
    }

    NSURL *url = self.ppdFiles[row];

    [[NSWorkspace sharedWorkspace]
        selectFile:url.path
        inFileViewerRootedAtPath:
            url.URLByDeletingLastPathComponent.path];
}



#pragma mark - TSV Export

- (NSString *)TSVHeader
{
    return @"用紙サイズ\t向き\t幅(pt)\t高さ(pt)\t幅(mm)\t高さ(mm)\t上(pt)\t右(pt)\t下(pt)\t左(pt)\t上(mm)\t右(mm)\t下(mm)\t左(mm)";
}

- (NSString *)TSVForPaper:(PPDPaper *)paper
{
    CGFloat w = paper.width;
    CGFloat h = paper.height;
    NSString *orientation = (w > h) ? @"横" : @"縦";

    NSString *top = @"";
    NSString *right = @"";
    NSString *bottom = @"";
    NSString *left = @"";
    NSString *topMM = @"";
    NSString *rightMM = @"";
    NSString *bottomMM = @"";
    NSString *leftMM = @"";

    if (paper.hasImageableArea) {
        top = [NSString stringWithFormat:@"%.2f", paper.top];
        right = [NSString stringWithFormat:@"%.2f", paper.right];
        bottom = [NSString stringWithFormat:@"%.2f", paper.bottom];
        left = [NSString stringWithFormat:@"%.2f", paper.left];
        topMM = [NSString stringWithFormat:@"%.2f", paper.top * 25.4 / 72.0];
        rightMM = [NSString stringWithFormat:@"%.2f", paper.right * 25.4 / 72.0];
        bottomMM = [NSString stringWithFormat:@"%.2f", paper.bottom * 25.4 / 72.0];
        leftMM = [NSString stringWithFormat:@"%.2f", paper.left * 25.4 / 72.0];
    }

    return [NSString stringWithFormat:
        @"%@\t%@\t%.2f\t%.2f\t%.2f\t%.2f\t%@\t%@\t%@\t%@\t%@\t%@\t%@\t%@",
        paper.name,
        orientation,
        w,
        h,
        w * 25.4 / 72.0,
        h * 25.4 / 72.0,
        top,
        right,
        bottom,
        left,
        topMM,
        rightMM,
        bottomMM,
        leftMM];
}

- (NSString *)TSVForAllPapers
{
    NSMutableString *result = [NSMutableString stringWithString:[self TSVHeader]];

    for (PPDPaper *paper in self.papers) {
        [result appendString:@"\n"];
        [result appendString:[self TSVForPaper:paper]];
    }

    return result;
}

- (void)copySelectedPaper:(id)sender
{
    NSInteger row = self.paperTableView.selectedRow;
    if (row < 0 || row >= self.papers.count) {
        return;
    }

    NSString *text = [NSString stringWithFormat:@"%@\n%@",
                      [self TSVHeader],
                      [self TSVForPaper:self.papers[row]]];

    NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
    [pasteboard clearContents];
    [pasteboard setString:text forType:NSPasteboardTypeString];
}

- (void)savePaperList:(id)sender
{
    if (self.papers.count == 0 || self.ppdTableView.selectedRow < 0 ||
        self.ppdTableView.selectedRow >= self.ppdFiles.count) {
        return;
    }

    NSURL *ppdURL = self.ppdFiles[self.ppdTableView.selectedRow];
    NSString *name = ppdURL.lastPathComponent;

    if ([name.lowercaseString hasSuffix:@".gz"]) {
        name = [name stringByDeletingPathExtension];
    }
    name = [name stringByDeletingPathExtension];

    NSString *fileName = [name stringByAppendingString:@"_用紙一覧.tsv"];

    NSSavePanel *panel = [NSSavePanel savePanel];
    panel.nameFieldStringValue = fileName;

    panel.allowedContentTypes = @[UTTypeTabSeparatedText];
    panel.canCreateDirectories = YES;

    if ([panel runModal] != NSModalResponseOK || !panel.URL) {
        return;
    }

    NSError *error = nil;
    BOOL success = [[self TSVForAllPapers]
                    writeToURL:panel.URL
                    atomically:YES
                    encoding:NSUTF8StringEncoding
                    error:&error];

    if (!success) {
        NSLog(@"TSV Save Error: %@", error.localizedDescription);
    }
}

@end

#pragma mark - Main

int main(int argc, const char * argv[])
{
    @autoreleasepool {

        NSApplication *app = [NSApplication sharedApplication];

        AppDelegate *delegate = [[AppDelegate alloc] init];

        app.delegate = delegate;

        [app run];
    }

    return 0;
}
