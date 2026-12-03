import 'package:material_ui/material_ui.dart';

import 'glass_tokens.dart';

/// Old T-002 type names, mapped to the Outfit [TextStyles]. Colour comes from the theme.
// shortcut: dark only, T-023/T-025 remove this layer.
abstract final class AppType {
  static const family = TextStyles.family;

  static TextStyle _s(TextStyle t) => t.copyWith(color: null, inherit: true);

  static final display = _s(TextStyles.pageTitle);
  static final title = _s(TextStyles.title);
  static final subtitle = _s(TextStyles.headline);
  static final body = _s(TextStyles.body);
  static final label = _s(TextStyles.chip);
  static final caption = _s(TextStyles.bodySm.copyWith(fontSize: 12, height: 1.35));
}
