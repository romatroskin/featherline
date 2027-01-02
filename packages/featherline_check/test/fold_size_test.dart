import 'package:featherline/featherline.dart';
import 'package:featherline_check/featherline_check.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a folded size tells the screen where its fold is', () {
    expect(CheckSize.phone.displayFeatures, isEmpty);
    const Size book = Size(720, 840);
    final Fold? down = Fold.from(CheckSize.book.displayFeatures, book);
    expect(down?.way, FoldWay.down);
    expect(down?.bounds.left, 360);
    expect(down?.isHinge, isFalse);
    expect(Fold.from(CheckSize.tabletop.displayFeatures, const Size(412, 900))?.way, FoldWay.across);
    final Fold? hinge = Fold.from(CheckSize.twoScreens.displayFeatures, const Size(1108, 720));
    expect(hinge?.isHinge, isTrue);
    expect(hinge?.bounds.width, 28);
  });
}
