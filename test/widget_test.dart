import "package:flutter_test/flutter_test.dart";
import "package:elifba_play/data/letter_database.dart";

void main() {
  test("LetterDatabase has 28 letters", () {
    expect(LetterDatabase.all.length, 28);
  });
}
