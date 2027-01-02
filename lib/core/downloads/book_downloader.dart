import 'dart:async';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../database/app_database.dart';

/// Only publisher-hosted PDFs explicitly reviewed for personal downloading.
class BookDownload {
  final String title, category, url, attribution;
  const BookDownload(this.title,this.category,this.url,this.attribution);
}

const reviewedDownloads = <BookDownload>[
  BookDownload('Communication, Healthy Relationships, and Consent','Sexuality',
    'https://opentextbc.ca/isvinternational/open/download?type=pdf',
    'BCcampus · International Student Resource Development Team · CC BY 4.0'),
  BookDownload('Principles of Economics 3e','Quant',
    'https://assets.openstax.org/oscms-prodcms/media/documents/principles-economics-3e_-_WEB.pdf',
    'OpenStax / Rice University · publisher PDF; terms inside edition'),
  BookDownload('Principles of Finance','Quant',
    'https://assets.openstax.org/oscms-prodcms/media/documents/PrinciplesofFinance-WEB.pdf',
    'OpenStax / Rice University · publisher PDF; terms inside edition'),
  BookDownload('Introductory Statistics 2e','Quant',
    'https://assets.openstax.org/oscms-prodcms/media/documents/Introductory_Statistics_2e_-_WEB.pdf',
    'OpenStax / Rice University · CC BY 4.0'),
  BookDownload('Introductory Business Statistics 2e','Quant',
    'https://assets.openstax.org/oscms-prodcms/media/documents/Introductory_Business_Statistics_2e_-_WEB.pdf',
    'OpenStax / Rice University · CC BY 4.0'),
  BookDownload('Principles of Microeconomics 3e','Quant',
    'https://assets.openstax.org/oscms-prodcms/media/documents/Microeconomics3e-WEB.pdf',
    'OpenStax / Rice University · terms in edition'),
];

/// One download per instance. Cancellation closes the connection; partial files
/// never become archive records. No automatic addition to Study.
class BookDownloader {
  static const maxBytes = 100 * 1024 * 1024;
  final HttpClient _client = HttpClient()..connectionTimeout=const Duration(seconds:30);
  bool _cancelled=false;
  void cancel(){_cancelled=true;_client.close(force:true);}
  void _check(){if(_cancelled)throw StateError('Download cancelled');}

  Future<void> download(BookDownload book, void Function(int,int?) progress) async {
    File? partial;
    File? destination;
    bool committed=false;
    try {
      final uri=Uri.parse(book.url);
      if(uri.scheme!='https'||!(uri.host=='assets.openstax.org'||
          (uri.host=='opentextbc.ca'&&uri.path=='/isvinternational/open/download'&&uri.query=='type=pdf')))throw StateError('Unapproved source');
      final request=await _client.getUrl(uri);
      request.followRedirects=false;
      final response=await request.close().timeout(const Duration(seconds:45));
      if(response.statusCode!=200)throw StateError('Source returned HTTP ${response.statusCode}');
      final length=response.contentLength;
      if(length>maxBytes)throw StateError('Book exceeds 100 MB limit');
      final root=Directory(p.join((await getApplicationDocumentsDirectory()).path,'library'));
      await root.create(recursive:true);
      final name='download_${DateTime.now().microsecondsSinceEpoch}.pdf';
      destination=File(p.join(root.path,name));
      partial=File('${destination.path}.part');
      final sink=partial.openWrite();
      int received=0;
      final header=<int>[];
      try {
        await for(final chunk in response.timeout(const Duration(seconds:45))){
          _check();
          received+=chunk.length;
          if(received>maxBytes)throw StateError('Book exceeds 100 MB limit');
          if(header.length<5)header.addAll(chunk.take(5-header.length));
          sink.add(chunk);
          progress(received,length>0?length:null);
        }
      } finally {await sink.close();}
      _check();
      if(length>=0&&received!=length)throw StateError('Incomplete download');
      if(String.fromCharCodes(header)!='%PDF-')throw StateError('Source is not a PDF');
      await partial.rename(destination.path);
      final db=await AppDatabase.instance.database;
      _check();
      await db.insert('books',{
        'title':book.title,'author':book.url.contains('opentextbc.ca')?'International Student Resource Development Team':'OpenStax','subject':book.category,
        'format':'pdf','relative_path':name,'progress':0.0,'in_study':0,'current_page':0,
      });
      committed=true;
    } finally {
      _client.close(force:true);
      if(partial!=null&&await partial.exists())await partial.delete();
      if(!committed&&destination!=null&&await destination.exists())await destination.delete();
    }
  }
}
