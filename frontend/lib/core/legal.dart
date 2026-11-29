import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:frontend/l10n/l10n.dart';

/// Public policy pages, hosted with the web app (frontend/web/*.html).
/// Google Play needs these URLs in the store listing too.
const legalSiteUrl = 'https://niikat.com';

enum LegalPage {
  privacy('privacy'),
  terms('terms'),
  communityGuidelines('community-guidelines'),
  childSafety('child-safety'),
  deleteAccount('delete-account');

  final String file;
  const LegalPage(this.file);

  Uri get uri => Uri.parse('$legalSiteUrl/$file');
}

Future<void> openLegalPage(LegalPage page) async {
  await launchUrl(page.uri, mode: LaunchMode.externalApplication);
}

/// Shown under every "sign in" button: continuing means accepting the Terms
/// (Google Play's user-generated-content policy requires users to agree
/// before they can post) and confirming the 18+ age requirement.
class LegalConsentNote extends StatelessWidget {
  final Color? color;

  const LegalConsentNote({super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 12, color: color ?? Colors.black54);
    final linkStyle = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      minimumSize: const Size(0, 32),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    return Column(
      children: [
        Text(context.l10n.byContinuingYouConfirmYouAre, textAlign: TextAlign.center, style: style),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton(
              style: linkStyle,
              onPressed: () => openLegalPage(LegalPage.terms),
              child: Text(context.l10n.termsOfService, style: const TextStyle(fontSize: 12)),
            ),
            TextButton(
              style: linkStyle,
              onPressed: () => openLegalPage(LegalPage.privacy),
              child: Text(context.l10n.privacyPolicy, style: const TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ],
    );
  }
}
