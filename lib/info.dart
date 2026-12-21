import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'style.dart';

const String siteUrl = 'https://abdelrahman-moataz.github.io/Tarot/';
const String artUrl = 'https://commons.wikimedia.org/wiki/Category:Rider-Waite_tarot_deck';
const String musicUrl = 'https://www.scottbuckley.com.au/library/incantation/';
const String ccUrl = 'https://creativecommons.org/licenses/by/4.0/';

/// A plain, quiet index to the two screens nobody opens twice: the privacy
/// note and the credits. Reached from the small info button on the daily
/// screen and from the footer of the web landing page.
class InfoScreen extends StatelessWidget {
  const InfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: night,
      appBar: AppBar(
        backgroundColor: night,
        foregroundColor: ink,
        elevation: 0,
        title: const Text('معلومات', style: TextStyle(fontFamily: 'Tajawal', fontSize: 18)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _row(
            context,
            'الخصوصية',
            'إيه اللي بيتحفظ فين، وإن مفيش حاجة بتتبعت لحد.',
            const PrivacyScreen(),
          ),
          const Divider(color: hair, height: 1),
          _row(
            context,
            'عن التطبيق',
            'الكروت، والصور، ومين عمل التطبيق.',
            const AboutScreen(),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String title, String sub, Widget page) => InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: ink)),
                    const SizedBox(height: 4),
                    Text(sub, style: const TextStyle(fontSize: 13, height: 1.6, color: muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_left, color: muted, size: 20),
            ],
          ),
        ),
      );
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: night,
      appBar: AppBar(
        backgroundColor: night,
        foregroundColor: ink,
        elevation: 0,
        title: const Text('الخصوصية', style: TextStyle(fontFamily: 'Tajawal', fontSize: 18)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: const [
          _Point(
            'مفيش حساب',
            'مفيش تسجيل دخول ومفيش بريد ومفيش رقم تليفون. بتفتح التطبيق وبتستخدمه.',
          ),
          _Point(
            'كل حاجة على تليفونك',
            'الكارت اللي سحبته، والتلات كروت، ووقت التذكير اللي اخترته، بيتحفظوا على الجهاز نفسه. '
                'لو مسحت التطبيق، بيروحوا معاه.',
          ),
          _Point(
            'القراءة الكاملة هي الحاجة الوحيدة اللي بتطلع من التليفون',
            'لما تدوس «اقرا التلاتة»، سؤالك (لو كتبته) وقراية التلات كروت بيتبعتوا لخدمة القراءة '
                'عشان تجمعهم في قراءة واحدة، والخدمة دي بتبعتها لمزوّد الذكاء الاصطناعي اللي بيكتبها. '
                'مفيش اسمك ولا رقمك ولا إيميلك ولا أي حاجة عنك بتتبعت، ومفيش حاجة بتتحفظ عندنا، '
                'والقراءة نفسها بتتعرض على الشاشة وبس.',
          ),
          _Point(
            'الباقي شغال من غير نت',
            'كارت النهاردة، والتلات كروت، وقراية كل كارت طالع ومقلوب، ومكتبة الـ٧٨ كارت: كلها محملة '
                'مع التطبيق وبتشتغل من غير إنترنت. اللي محتاج نت هو القراءة الكاملة بس، ولو النت قطع '
                'بتلاقي قراية كل كارت لوحده زي ما هي.',
          ),
          _Point(
            'مفيش إعلانات ولا تتبع',
            'مفيش إعلانات، ومفيش أدوات تحليل، ومفيش تتبع ليك ولا لحاجة بتعملها في التطبيق.',
          ),
          _Point(
            'الإشعار',
            'التذكير اليومي بيتبعت من تليفونك نفسه. صلاحية الإشعارات مستخدمة في التذكير بس، '
                'ولو قفلتها من إعدادات التليفون التذكير بيقف.',
          ),
          _Point(
            'الصور',
            'صور الكروت ملكية عامة ومحملة مع التطبيق، فمفيش صور بتتحمل من النت وقت الاستخدام.',
          ),
        ],
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: night,
      appBar: AppBar(
        backgroundColor: night,
        foregroundColor: ink,
        elevation: 0,
        title: const Text('عن التطبيق', style: TextStyle(fontFamily: 'Tajawal', fontSize: 18)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const _Point(
            '٧٨ كارت',
            'كل كروت التاروت: ٢٢ كارت كبار و٥٦ كارت صغار على أربع سلاسل، وقراءة بالمصري '
                'لكل كارت في الوضعين: طالع ومقلوب.',
          ),
          const _Point(
            'الرسومات',
            'رسومات ديك رايدر وايت من سنة ١٩٠٩، وهي ملكية عامة لأنها اتنشرت قبل ١٩٣١. '
                'الصور جاية من ويكيميديا كومنز.',
            link: artUrl,
            linkLabel: 'المصدر على ويكيميديا كومنز',
          ),
          const _Point(
            'القراءات',
            'مكتوبة للتطبيق بالعامية المصرية، مش مترجمة.',
          ),
          const _Point(
            'الموسيقى',
            '"Incantation" Scott Buckley (scottbuckley.com.au)\n'
                'مرخّصة تحت Creative Commons: By Attribution 4.0',
            link: ccUrl,
            linkLabel: 'نص الترخيص — creativecommons.org/licenses/by/4.0',
          ),
          const SizedBox(height: 26),
          const Divider(color: hair, height: 1),
          const SizedBox(height: 18),
          Center(
            child: InkWell(
              onTap: () => launchUrl(Uri.parse(siteUrl), mode: LaunchMode.externalApplication),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                child: Text('Made by LookersHub',
                    style: TextStyle(fontSize: 14, color: gold, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Point extends StatelessWidget {
  final String title;
  final String body;
  final String? link;
  final String? linkLabel;
  const _Point(this.title, this.body, {this.link, this.linkLabel});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ink)),
          const SizedBox(height: 6),
          Text(body, style: const TextStyle(fontSize: 13.5, height: 1.85, color: muted)),
          if (link != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: InkWell(
                onTap: () => launchUrl(Uri.parse(link!), mode: LaunchMode.externalApplication),
                child: Text(linkLabel ?? link!,
                    style: const TextStyle(fontSize: 12.5, color: gold, height: 1.6)),
              ),
            ),
        ],
      ),
    );
  }
}
