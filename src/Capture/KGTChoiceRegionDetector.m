#import "KGTChoiceRegionDetector.h"
#import <math.h>

@interface KGTChoiceGroup ()
@property (nonatomic, copy, readwrite) NSArray<KGTRecognizedText *> *items;
@property (nonatomic, readwrite) CGRect normalizedBoundingBox;
@property (nonatomic, readwrite) CGFloat confidence;
@end

@implementation KGTChoiceGroup
@end

@implementation KGTChoiceRegionDetector

- (KGTChoiceGroup *)detectChoiceGroupInRecognitions:(NSArray<KGTRecognizedText *> *)items {
    if (items.count < 2) return nil;

    NSArray<KGTRecognizedText *> *sorted = [items sortedArrayUsingComparator:
        ^NSComparisonResult(KGTRecognizedText *a, KGTRecognizedText *b) {
            CGFloat ay = CGRectGetMidY(a.normalizedBoundingBox);
            CGFloat by = CGRectGetMidY(b.normalizedBoundingBox);
            if (fabs(ay - by) < 0.0001) {
                return CGRectGetMinX(a.normalizedBoundingBox) < CGRectGetMinX(b.normalizedBoundingBox)
                    ? NSOrderedAscending : NSOrderedDescending;
            }
            return ay > by ? NSOrderedAscending : NSOrderedDescending;
        }];

    // Build candidate vertical runs. Choice rows normally share a left edge,
    // have comparable heights, and are separated by regular vertical gaps.
    NSMutableArray<NSArray<KGTRecognizedText *> *> *runs = [NSMutableArray array];
    NSMutableArray<KGTRecognizedText *> *run = [NSMutableArray array];
    for (KGTRecognizedText *item in sorted) {
        CGRect box = item.normalizedBoundingBox;
        if (run.count == 0) {
            [run addObject:item];
            continue;
        }
        KGTRecognizedText *previous = run.lastObject;
        CGRect prev = previous.normalizedBoundingBox;
        CGFloat gap = CGRectGetMinY(prev) - CGRectGetMaxY(box);
        CGFloat maxHeight = MAX(prev.size.height, box.size.height);
        CGFloat leftDelta = fabs(CGRectGetMinX(prev) - CGRectGetMinX(box));
        BOOL sameColumn = leftDelta <= 0.075;
        BOOL plausibleGap = gap >= -maxHeight * 0.35 && gap <= MAX(0.11, maxHeight * 2.8);
        BOOL similarHeight = MIN(prev.size.height, box.size.height) / MAX(0.001, maxHeight) >= 0.42;
        if (sameColumn && plausibleGap && similarHeight) {
            [run addObject:item];
        } else {
            if (run.count >= 2) [runs addObject:[run copy]];
            [run removeAllObjects];
            [run addObject:item];
        }
    }
    if (run.count >= 2) [runs addObject:[run copy]];
    if (runs.count == 0) return nil;

    // Prefer the longest compact run, not a fixed number of answers.
    NSArray<KGTRecognizedText *> *best = nil;
    CGFloat bestScore = 0;
    for (NSArray<KGTRecognizedText *> *candidate in runs) {
        CGFloat confidence = 0, minX = CGFLOAT_MAX, maxX = 0, minY = CGFLOAT_MAX, maxY = 0;
        for (KGTRecognizedText *item in candidate) {
            CGRect box = item.normalizedBoundingBox;
            confidence += item.confidence;
            minX = MIN(minX, CGRectGetMinX(box));
            maxX = MAX(maxX, CGRectGetMaxX(box));
            minY = MIN(minY, CGRectGetMinY(box));
            maxY = MAX(maxY, CGRectGetMaxY(box));
        }
        confidence /= candidate.count;
        CGFloat height = MAX(0.001, maxY - minY);
        CGFloat width = MAX(0.001, maxX - minX);
        CGFloat compactness = MIN(1.0, height / (width * 2.8));
        CGFloat score = confidence * compactness * MIN(1.0, candidate.count / 3.0);
        if (candidate.count >= 2 && score > bestScore) {
            bestScore = score;
            best = candidate;
        }
    }
    if (!best) return nil;

    CGFloat minX = CGFLOAT_MAX, minY = CGFLOAT_MAX, maxX = 0, maxY = 0, confidence = 0;
    for (KGTRecognizedText *item in best) {
        CGRect box = item.normalizedBoundingBox;
        minX = MIN(minX, CGRectGetMinX(box));
        minY = MIN(minY, CGRectGetMinY(box));
        maxX = MAX(maxX, CGRectGetMaxX(box));
        maxY = MAX(maxY, CGRectGetMaxY(box));
        confidence += item.confidence;
    }
    KGTChoiceGroup *group = [[KGTChoiceGroup alloc] init];
    group.items = best;
    group.normalizedBoundingBox = CGRectMake(minX, minY, maxX - minX, maxY - minY);
    group.confidence = confidence / best.count;
    return group;
}

@end
