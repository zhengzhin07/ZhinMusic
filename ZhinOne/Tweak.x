#import "ZM.h"
// Class-local UIKit layout callbacks are installed by ZMStart after the host launches.
%ctor {
    dispatch_async(dispatch_get_main_queue(), ^{ ZMStart(); });
}
