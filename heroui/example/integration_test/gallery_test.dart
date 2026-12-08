import 'overlay_smoke_test.dart' as overlay;
import 'button_test.dart' as button;
import 'card_test.dart' as card;
import 'catalog_progress_test.dart' as catalog_progress;
import 'native_batch_acceptance_test.dart' as native_batch;
import 'profile_test.dart' as profile;
import 'select_test.dart' as select;
import 'text_field_test.dart' as text_field;

void main() {
  button.main();
  card.main();
  text_field.main();
  select.main();
  profile.main();
  native_batch.main();
  overlay.main();
  catalog_progress.main();
}
