// What the accessibility walk emits, against stand-in UIView objects on macOS (no simulator needed).
//
//   hooks/test.sh
#define AGENTSIM_AX_TEST 1
// Foundation's MacTypes.h has its own Rect, so the walk's frame type is renamed here.
#define Rect AxRect
#include "../ax.c"
#undef Rect
#import <Foundation/Foundation.h>

// macOS has no UIKit, so this class is the only "UIView" the walk's kind() check can find.
@interface UIView : NSObject
@property(copy) NSString *accessibilityIdentifier, *accessibilityLabel;
@property BOOL isAccessibilityElement;
@property(copy) NSArray *subviews;
@property AxRect box;
@end
@implementation UIView
- (AxRect)accessibilityFrame { return self.box; }
- (BOOL)isHidden { return NO; }
- (double)alpha { return 1; }
@end

static UIView *view(NSString *ident, NSString *label, BOOL element, AxRect box, NSArray *subviews) {
	UIView *v = [UIView new];
	v.accessibilityIdentifier = ident;
	v.accessibilityLabel = label;
	v.isAccessibilityElement = element;
	v.box = box;
	v.subviews = subviews ?: @[];
	return v;
}

static const char *walked(UIView *root) {
	len = 0;
	if (buf) buf[0] = 0;
	emitted = 0;
	walk(root, 0);
	return buf ? buf : "";
}

static int failures;
static void expect(bool ok, const char *what, const char *out) {
	if (ok) return;
	failures++;
	fprintf(stderr, "FAIL: %s\n--- walk output ---\n%s\n", what, out);
}

int main(void) {
	@autoreleasepool {
		AxRect card = {16, 300, 370, 56}, text = {24, 316, 80, 24}, none = {0, 0, 0, 0};

		// Soak round 5 (Gnosis): the simulator listed SEX_AT_BIRTH_SCREEN_OPTION_FEMALE; this walk did not.
		const char *out = walked(view(nil, nil, NO, card, @[view(@"SEX_AT_BIRTH_SCREEN_OPTION_FEMALE", nil, NO, card,
			@[view(nil, @"Female", YES, text, nil)])]));
		expect(strstr(out, "\"id\":\"SEX_AT_BIRTH_SCREEN_OPTION_FEMALE\"") != NULL, "a container with an id is emitted", out);
		expect(strstr(out, "\"group\"") != NULL, "the container is marked as a group", out);
		expect(strstr(out, "\"label\":\"Female\"") != NULL, "the container's children are still emitted", out);
		expect(emitted == 2, "the container and its child, and nothing else", out);

		out = walked(view(@"HIDDEN_ROW", nil, NO, none, @[view(nil, @"Female", YES, text, nil)]));
		expect(strstr(out, "HIDDEN_ROW") == NULL, "a container with no size is not emitted", out);
		expect(strstr(out, "\"label\":\"Female\"") != NULL, "its child is still emitted", out);

		out = walked(view(nil, nil, NO, card, @[view(nil, @"Female", YES, text, nil)]));
		expect(emitted == 1 && strstr(out, "\"group\"") == NULL, "a container with no id emits only its child", out);

		out = walked(view(@"SUBMIT", @"Continue", YES, card, @[view(nil, @"inside", YES, text, nil)]));
		expect(emitted == 1 && strstr(out, "\"group\"") == NULL, "an accessibility element is emitted once, as before", out);
	}
	if (failures) return 1;
	puts("ax walk: all checks passed");
	return 0;
}
