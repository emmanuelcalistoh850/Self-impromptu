import 'package:flutter/material.dart';
import '../../core/downloads/book_downloader.dart';
import 'package:url_launcher/url_launcher.dart';

/// Curated discovery links, not installed books. Import downloaded files in Archive.
class CatalogueEntry {
  final String title, category, level, source, url, note;
  const CatalogueEntry(this.title,this.category,this.level,this.source,this.url,this.note);
}

const catalogueEntries = <CatalogueEntry>[
  CatalogueEntry('Communication, Healthy Relationships, and Consent','Sexuality','Beginner','BCcampus','https://opentextbc.ca/isvinternational/','Communication, boundaries and consent; PDF includes limited interactive content.'),
  CatalogueEntry('Building Maintenance & Construction','Manual Labour','Beginner','University of Hawaii','https://pressbooks-dev.oer.hawaii.edu/buildingmaintenance/','Clifford Rutherford; tools, maintenance and shop safety; CC BY 4.0.'),
  CatalogueEntry('Common Hand Tools and Their Uses','Manual Labour','Beginner','BCcampus','https://collection.bccampus.ca/textbook/BzEe9fcq/','Camosun College; trade tools; CC BY 4.0 except where noted.'),
  CatalogueEntry('Basic Carpentry - Materials, Tools and Techniques','Manual Labour','Beginner','UNIDO','https://www.unido.org/learning-resources/basic-carpentry-materials-tools-and-techniques','Vocational training manual; access and download terms vary.'),
  CatalogueEntry('Principles of Management','Life Skills','Foundation','OpenStax','https://openstax.org/details/books/principles-management','Planning, leadership and decision-making.'),
  CatalogueEntry('Psychology 2e','Sexuality','Foundation','OpenStax','https://openstax.org/details/books/psychology-2e','Human behaviour, relationships and sexuality; broader psychology.'),
  CatalogueEntry('Lifespan Development','Sexuality','Beginner','OpenStax','https://openstax.org/details/books/lifespan-development','Development across the lifespan; includes sexuality.'),
  CatalogueEntry('College Success','Life Skills','Beginner','OpenStax','https://openstax.org/details/books/college-success','Study habits, communication and time management.'),
  CatalogueEntry('Introduction to Business 2e','Life Skills','Beginner','OpenStax','https://openstax.org/details/books/introduction-business-2e','Business fundamentals and workplace skills.'),
  CatalogueEntry('Entrepreneurship','Life Skills','Beginner','OpenStax','https://openstax.org/details/books/entrepreneurship','Business planning, financing and risk.'),
  CatalogueEntry('Organizational Behavior','Life Skills','Foundation','OpenStax','https://openstax.org/details/books/organizational-behavior','Teamwork, leadership and workplace behaviour.'),
  CatalogueEntry('Introductory Statistics 2e','Quant','Foundation','OpenStax','https://openstax.org/details/books/introductory-statistics-2e','Probability, sampling and inference; CC BY.'),
  CatalogueEntry('Introductory Business Statistics 2e','Quant','Foundation','OpenStax','https://openstax.org/details/books/introductory-business-statistics-2e','Applied statistics and regression; CC BY.'),
  CatalogueEntry('Principles of Microeconomics 3e','Quant','Beginner','OpenStax','https://openstax.org/details/books/principles-microeconomics-3e','Incentives, market structure and information; terms in edition.'),
  CatalogueEntry('Principles of Economics 3e','Quant','Beginner','OpenStax','https://openstax.org/details/books/principles-economics-3e','Economic incentives and market behaviour; CC BY.'),
  CatalogueEntry('Principles of Finance','Quant','Foundation','OpenStax','https://openstax.org/details/books/principles-finance','Finance foundations; CC BY.'),
  CatalogueEntry('Basic Blueprint Reading','Civil Engineering','Beginner','Open Oregon','https://open.umn.edu/opentextbooks/01/subjects/engineering','Engineering catalogue; verify edition and licence.'),
  CatalogueEntry('DC Electrical Circuit Analysis','Electrical Engineering','Beginner','Open Textbook Library','https://open.umn.edu/opentextbooks/subjects/electrical','Find the Fiore edition; verify licence.'),
  CatalogueEntry('Fundamentals of Electrical Engineering I','Electrical Engineering','Foundation','eCampusOntario','https://openlibrary-repo.ecampusontario.ca/jspui/handle/123456789/440','Check edition and attribution before downloading.'),
  CatalogueEntry('Spanish learning resources','Language','Beginner','University of Washington','https://guides.lib.uw.edu/research/learnspanish/oer','Resource directory; select a freely licensed title.'),
  CatalogueEntry('Six Ways of Being Religious','Religious Books','Beginner','Open Textbook Library','https://open.umn.edu/opentextbooks/reviews/2287','Review page; verify edition and access.'),
  CatalogueEntry('College Physics 2e','Science','Foundation','OpenStax','https://openstax.org/details/books/college-physics-2e','College physics; CC BY.'),
  CatalogueEntry('Anatomy and Physiology 2e','Science','Foundation','OpenStax','https://openstax.org/details/books/anatomy-and-physiology-2e','Human anatomy and physiology; CC BY.'),
  CatalogueEntry('World History Volume 1','History','Beginner','OpenStax','https://openstax.org/details/books/world-history-volume-1','World history to 1500; verify edition licence.'),
  CatalogueEntry('World Regional Geography','Geography','Beginner','Open Textbook Library','https://open.umn.edu/opentextbooks/textbooks/world-regional-geography-people-places-and-globalization','Regional geography; verify edition licence.'),
  CatalogueEntry('Introduction to Human Sexuality 2e','Sexuality','Beginner','Open Oregon','https://openoregon.pressbooks.pub/introtohumansexuality2e/','Sexual health and human sexuality; verify licence.'),
];

/// Destination classification only; it does not establish a download licence.
enum CatalogueSourceType { bookPage, directory, review }

CatalogueSourceType sourceType(CatalogueEntry entry) {
  const directories = {
    'Basic Blueprint Reading', 'DC Electrical Circuit Analysis',
    'Spanish learning resources',
  };
  if (directories.contains(entry.title)) return CatalogueSourceType.directory;
  if (entry.title == 'Six Ways of Being Religious') return CatalogueSourceType.review;
  return CatalogueSourceType.bookPage;
}

String sourceTypeLabel(CatalogueSourceType type) {
  switch (type) {
    case CatalogueSourceType.bookPage: return 'Book page';
    case CatalogueSourceType.directory: return 'Resource directory';
    case CatalogueSourceType.review: return 'Review page';
  }
}

class StudyCataloguePage extends StatefulWidget {
  const StudyCataloguePage({super.key});
  @override
  State<StudyCataloguePage> createState()=>_StudyCataloguePageState();
}

class _StudyCataloguePageState extends State<StudyCataloguePage> {
  String category='All', level='All', search='', sourceFilter='All';
  Future<void> download(BookDownload book) async {
    final result=await showDialog<bool>(context:context,barrierDismissible:false,
      builder:(_)=>_DownloadDialog(book:book));
    if(mounted&&result==true)ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content:Text('Saved to archive. Add to Study separately.')));
  }
  Future<void> open(CatalogueEntry entry) async {
    final uri=Uri.parse(entry.url);
    try {
      if(!await launchUrl(uri,mode:LaunchMode.externalApplication)) {
        throw StateError('Could not open source');
      }
    } catch (_) {
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Could not open the source. Check your browser and connection.')));
    }
  }
  @override
  Widget build(BuildContext context) {
    final categories=catalogueEntries.map((e)=>e.category).toSet().toList()..sort();
    const levels=['Beginner','Foundation','Intermediate','Advanced','Proficiency'];
    final entries=catalogueEntries.where((e)=>
      (category=='All'||e.category==category)&&(level=='All'||e.level==level)&&
      (sourceFilter=='All'||sourceTypeLabel(sourceType(e))==sourceFilter)&&
      ('${e.title} ${e.category} ${e.source}'.toLowerCase().contains(search.toLowerCase().trim()))).toList();
    return Scaffold(
      appBar:AppBar(title:const Text('Free study catalogue')),
      body:ListView(padding:const EdgeInsets.all(16),children:[
        const Text('Discovery links, not downloaded books. Open a source, check its licence and download a PDF or EPUB if available. Then import it into the archive and add it to Study separately.'),
        const SizedBox(height:12),
        TextField(decoration:const InputDecoration(labelText:'Search titles or sources',prefixIcon:Icon(Icons.search)),onChanged:(v)=>setState(()=>search=v)),
        DropdownButtonFormField<String>(value:category,decoration:const InputDecoration(labelText:'Category'),
          items:[for(final c in ['All',...categories])DropdownMenuItem(value:c,child:Text(c))],onChanged:(v){if(v!=null)setState(()=>category=v);}),
        DropdownButtonFormField<String>(value:level,decoration:const InputDecoration(labelText:'Level'),
          items:[for(final l in ['All',...levels])DropdownMenuItem(value:l,child:Text(l))],onChanged:(v){if(v!=null)setState(()=>level=v);}),
        DropdownButtonFormField<String>(value:sourceFilter,decoration:const InputDecoration(labelText:'Source type'),
          items:[for(final t in ['All',...CatalogueSourceType.values.map(sourceTypeLabel)])DropdownMenuItem(value:t,child:Text(t))],
          onChanged:(v){if(v!=null)setState(()=>sourceFilter=v);}),
        const SizedBox(height:12),
        Text('${entries.length} resources'),
        if(entries.isEmpty)const Padding(padding:EdgeInsets.all(16),child:Text('No matching resources. Try another filter.')),
        for(final e in entries)Card(child:Column(children:[ListTile(
          title:Text(e.title),subtitle:Text('${e.category} · ${e.level}\n${e.source} · ${sourceTypeLabel(sourceType(e))}\n${e.note}'),
          isThreeLine:true,trailing:const Icon(Icons.open_in_new),onTap:()=>open(e)),
          for(final book in reviewedDownloads.where((b)=>b.title==e.title))
            TextButton.icon(onPressed:()=>download(book),icon:const Icon(Icons.download),
              label:const Text('Download PDF to archive')),
        ])),
      ]),
    );
  }
}

class _DownloadDialog extends StatefulWidget {
  const _DownloadDialog({required this.book});
  final BookDownload book;
  @override
  State<_DownloadDialog> createState()=>_DownloadDialogState();
}

class _DownloadDialogState extends State<_DownloadDialog> {
  final downloader=BookDownloader();
  int received=0;
  int? total;
  bool started=false, cancelling=false;
  String? failure;
  Future<void> start() async {
    setState(()=>started=true);
    try {
      await downloader.download(widget.book,(n,t){
        if(mounted)setState((){received=n;total=t;});
      });
      if(mounted)Navigator.pop(context,true);
    } catch(e) {
      if(!mounted)return;
      if(cancelling){Navigator.pop(context,false);return;}
      setState(()=>failure='Download failed: $e');
    }
  }
  @override
  void dispose(){downloader.cancel();super.dispose();}
  @override
  Widget build(BuildContext context)=>PopScope(
    canPop:!started||failure!=null,
    child:AlertDialog(title:Text(widget.book.title),
      content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(widget.book.attribution),
        const Text('Publisher PDF · up to 100 MB. Mobile data and storage will be used.'),
        if(started&&failure==null)...[
          const SizedBox(height:12),
          LinearProgressIndicator(value:total==null?null:(received/total!).clamp(0.0,1.0)),
          Text('${(received/1048576).toStringAsFixed(1)} MB downloaded'),
        ],
        if(failure!=null)Text(failure!),
      ]),
      actions:[
        TextButton(onPressed:cancelling?null:(){
          if(started&&failure==null){setState(()=>cancelling=true);downloader.cancel();}
          else Navigator.pop(context,false);
        },child:Text(cancelling?'Cancelling…':'Close / cancel')),
        if(!started)FilledButton(onPressed:start,child:const Text('Download')),
      ]));
}
