import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:epubx/epubx.dart';
import 'package:html/parser.dart' as html;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/database/app_database.dart';

/// Offline reader. EPUB positions refer to reflowed text sections, not print pages.
class BookReader extends StatefulWidget {
  const BookReader({super.key, required this.book});
  final Map<String,Object?> book;
  @override
  State<BookReader> createState()=>_BookReaderState();
}

class _BookReaderState extends State<BookReader> {
  PdfControllerPinch? pdf;
  List<String>? sections;
  String? error;
  bool ready=false;
  int page=1, total=0;
  Future<void> writes=Future.value();
  bool get isPdf=>widget.book['format']=='pdf';

  @override
  void initState(){super.initState();page=((widget.book['current_page'] as num?)?.toInt()??1).clamp(1, 2147483647); load();}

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
        page=page.clamp(1,total);
        pdf=PdfControllerPinch(document:Future.value(document),initialPage:page);
        await save(page,total);
      }else{
        final book=await EpubReader.readBook(await file.readAsBytes());
        final chunks=<String>[];
        void collect(List<EpubChapter>? chapters){
          if(chapters==null)return;
          for(final chapter in chapters){
            final text=html.parse(chapter.HtmlContent??'').body?.text.trim()??'';
            if(text.isNotEmpty){
              final words=text.split(RegExp(r'\s+'));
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
        sections=chunks;total=chunks.length;page=page.clamp(1,total);
        await save(page,total);
      }
      if(mounted)setState(()=>ready=true);
    }catch(e){if(mounted)setState(()=>error=e.toString());}
  }

  Future<void> save(int position,int count) {
    final id=widget.book['id'];
    writes=writes.catchError((Object e){}).then((_) async {
      final db=await AppDatabase.instance.database;
      await db.update('books',{'current_page':position,'total_pages':count,'progress':position/count},where:'id=?',whereArgs:[id]);
    });
    return writes;
  }

  void move(int n){
    if(n<1||n>total)return;
    setState(()=>page=n);
    save(n,total).catchError((Object e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Progress could not be saved: $e')));
    });
  }

  @override
  void dispose(){pdf?.dispose();super.dispose();}

  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(widget.book['title'] as String,overflow:TextOverflow.ellipsis)),
    body:error!=null?Center(child:Padding(padding:const EdgeInsets.all(20),child:Text(error!))):
      !ready?const Center(child:CircularProgressIndicator()):
      Column(children:[
        Expanded(child:isPdf?
          PdfViewPinch(controller:pdf!,onPageChanged:move):
          SingleChildScrollView(key:ValueKey(page),padding:const EdgeInsets.all(20),
            child:Text(sections![page-1],style:Theme.of(context).textTheme.bodyLarge?.copyWith(height:1.6)))),
        SafeArea(top:false,child:Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
          IconButton(tooltip:'Previous page',onPressed:page<=1?null:(){
            if(isPdf){pdf!.previousPage(duration:const Duration(milliseconds:200),curve:Curves.easeInOut);}else{move(page-1);}
          },icon:const Icon(Icons.chevron_left)),
          Text('$page / $total'),
          IconButton(tooltip:'Next page',onPressed:page>=total?null:(){
            if(isPdf){pdf!.nextPage(duration:const Duration(milliseconds:200),curve:Curves.easeInOut);}else{move(page+1);}
          },icon:const Icon(Icons.chevron_right)),
        ])),
      ]),
  );
}
