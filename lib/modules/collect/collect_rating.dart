import 'package:kazumi/modules/bangumi/bangumi_item.dart';
import 'package:kazumi/modules/bangumi/bangumi_interest.dart';

String? collectRatingLabel(BangumiItem item, {BangumiInterest? interest}) {
  final personal = interest?.personalRating;
  if (personal != null) return '내 평점 $personal\u00a0점';
  if (item.ratingScore > 0) {
    return '평균 평점 ${item.ratingScore.toStringAsFixed(1)}\u00a0점';
  }
  return null;
}
