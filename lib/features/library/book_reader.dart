import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:epubx/epubx.dart';
import 'package:html/parser.dart' as html;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/database/app_database.dart';
import 'book_progress_events.dart';
import 'epub_words.dart';

/// Offline reader. PDF pages are detected from the document; EPUB positions
/// are readable text sections and are not represented as printed page numbers.
class BookReader extends StatefulWidget {
  const BookReader({super.key, required this.book});
  final Map<String,Object?> book;
  @override
  State<BookReader> createState()=>_BookReaderState();
}

class _BookReaderState extends State<BookReader> {
  PdfControllerPinch? pdf;
  PageController? epubPages;
  List<String>? sections;
  String? error;
  bool ready=false;
  int page=1, total=0;
  Future<void> writes=Future.value();
  bool get isPdf=>widget.book['format']=='pdf';

  @override
  void initState(){
    super.initState();
    page=((widget.book['current_page'] as num?)?.toInt()??0).clamp(1, 2147483647);
    load();
  }

  Future<void> load() async {
    try{
      final name=p.basename(widget.book['relative_path'] as String);
      final dir=await getApplicationDocumentsDirectory();
      final file=File(p.join(dir.path,'library',name));
      if(!await file.exists())throw StateError('Book file is missing. Restore or import it again.');
      if(isPdf){
        final document=await PdfDocument.openFile(file.path);
        if(!mounted){await document.close();return;}
        total=document.pagesCount;
        if(total<1)throw StateError('The PDF contains no readable pages.');
        page=page.clamp(1,total);
        pdf=PdfControllerPinch(document:Future.value(document),initialPage:page);
      }else{
        final book=await EpubReader.readBook(await file.readAsBytes());
        final chunks=<String>[];
        void collect(List<EpubChapter>? chapters){
          if(chapters==null)return;
          for(final chapter in chapters){
            final text=html.parse(chapter.HtmlContent??'').body?.text.trim()??'';
            if(text.isNotEmpty){
              final words=epubWords(text);
              for(var i=0;i<words.length;i+=350){
                final end=(i+350<words.length)?i+350:words.length;
                chunks.add(words.sublist(i,end).join(' '));
              }
            }
            collect(chapter.SubChapters);
          }
        }
        collect(book.Chapters);
        if(chunks.isEmpty)throw StateError('This EPUB has no readable text chapters.');
        if(!mounted)return;
        sections=chunks;
        total=chunks.length;
        page=page.clamp(1,total);
        epubPages=PageController(initialPage:page-1);
      }
      await save(page,total);
      if(mounted)setState(()=>ready=true);
    }catch(e){if(mounted)setState(()=>error=e.toString());}
  }

  Future<void> save(int position,int count) {
    final id=widget.book['id'];
    // Serialize writes so a fast swipe cannot let an older position overwrite
    // a newer one. The same books row is read by Archive and Study.
    writes=writes.catchError((Object e){}).then((_) async {
      final db=await AppDatabase.instance.database;
      await db.update('books',{
        'current_page':position,
        'total_pages':count,
        'progress':count>0?position/count:0.0,
      },where:'id=?',whereArgs:[id]);
      BookProgressEvents.notifyChanged();
    });
    return writes;
  }

  void move(int n){
    if(n<1||n>total||n==page)return;
    if(isPdf){
      if(n>page){
        pdf?.nextPage(duration:const Duration(milliseconds:180),curve:Curves.easeInOut);
      }else{
        pdf?.previousPage(duration:const Duration(milliseconds:180),curve:Curves.easeInOut);
      }
    }else{
      epubPages?.animateToPage(n-1,duration:const Duration(milliseconds:180),curve:Curves.easeInOut);
    }
  }

  void positionChanged(int value){
    final next=value.clamp(1,total);
    if(next==page)return;
    setState(()=>page=next);
    save(next,total).catchError((Object e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content:Text('Progress could not be saved: $e')),
      );
    });
  }

  @override
  void dispose(){
    pdf?.dispose();
    epubPages?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(widget.book['title'] as String,overflow:TextOverflow.ellipsis)),
    body:error!=null?Center(child:Padding(padding:const EdgeInsets.all(20),child:Text(error!))):
      !ready?const Center(child:CircularProgressIndicator()):
      Column(children:[
        Expanded(child:isPdf?
          PdfViewPinch(controller:pdf!,onPageChanged:positionChanged):
          PageView.builder(
            controller:epubPages,
            itemCount:total,
            onPageChanged:positionChanged,
            itemBuilder:(context,index)=>SingleChildScrollView(
              padding:const EdgeInsets.all(20),
              child:Text(sections![index],style:Theme.of(context).textTheme.bodyLarge?.copyWith(height:1.6)),
            ),
          )),
        SafeArea(top:false,child:Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
          IconButton(tooltip:'Previous page or section',onPressed:page<=1?null:()=>move(page-1),icon:const Icon(Icons.chevron_left)),
          Text(isPdf?'Page $page of $total':'Section $page of $total'),
          IconButton(tooltip:'Next page or section',onPressed:page>=total?null:()=>move(page+1),icon:const Icon(Icons.chevron_right)),
        ])),
      ]),
  );
}
