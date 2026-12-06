#import <UIKit/UIKit.h>
#import "Core.h"
#import "Menu.h"

__attribute__((constructor)) static void entry(void) {
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        sleep(6);
        Core_Start();
    });
}
