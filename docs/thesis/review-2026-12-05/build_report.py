"""Build an editable thesis with cached TOC and page map from its rendered PDF.
Usage: python build_report.py [--pdf rendered/LingoRoad_DATN_D29_BanThao_2026-12-05.pdf]
"""
from pathlib import Path
import argparse, json, re, unicodedata
from copy import deepcopy
from docx import Document
from docx.shared import Cm, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK, WD_TAB_ALIGNMENT, WD_TAB_LEADER
from docx.enum.section import WD_SECTION_START
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.opc.constants import RELATIONSHIP_TYPE as RT
from PIL import Image
from report_content import *

OUT=ROOT/'LingoRoad_DATN_D29_BanThao_2026-12-05.docx'
FONT='Times New Roman'
doc=Document()
index=[]
captions=[]
counter=0

def e(tag,**attrs):
    x=OxmlElement(tag)
    for k,v in attrs.items(): x.set(qn('w:'+k),str(v))
    return x

def setfont(run,size=13,bold=False,italic=False):
    run.font.name=FONT; run.font.size=Pt(size); run.bold=bold; run.italic=italic
    run.font.color.rgb=RGBColor(0,0,0)
    rp=run._element.get_or_add_rPr()
    fonts=rp.find(qn('w:rFonts'))
    if fonts is None: fonts=e('w:rFonts'); rp.insert(0,fonts)
    for a in ['ascii','hAnsi','cs','eastAsia']: fonts.set(qn('w:'+a),FONT)
    for a in list(fonts.attrib):
        if a.endswith('Theme'): del fonts.attrib[a]
    return run

for name in ['Normal','Body Text','Title','Subtitle','Heading 1','Heading 2','Heading 3','Caption','TOC Heading']:
    st=doc.styles[name]; st.font.name=FONT; st.font.size=Pt(13); st.font.color.rgb=RGBColor(0,0,0)
    rf=st.element.get_or_add_rPr().get_or_add_rFonts()
    for a in ['ascii','hAnsi','eastAsia','cs']: rf.set(qn('w:'+a),FONT)
    for a in list(rf.attrib):
        if a.endswith('Theme'): del rf.attrib[a]
    pf=st.paragraph_format; pf.space_before=Pt(3); pf.space_after=Pt(3); pf.line_spacing=1.15
    pf.widow_control=True
    if name.startswith('Heading'):
        st.font.bold=True; pf.keep_with_next=True; pf.space_before=Pt(9); pf.space_after=Pt(6)
doc.styles['Heading 1'].font.size=Pt(14)
for border in doc.styles['Title'].element.xpath('./w:pPr/w:pBdr/w:bottom'):
    border.set(qn('w:val'),'nil')
doc.styles['Normal'].paragraph_format.alignment=WD_ALIGN_PARAGRAPH.JUSTIFY
doc.styles['Normal'].paragraph_format.first_line_indent=Cm(1)

def para(text='',style=None,align=None,size=13,bold=False,italic=False,indent=True):
    p=doc.add_paragraph(style=style)
    if text: setfont(p.add_run(text),size,bold,italic)
    if align is not None: p.alignment=align
    if not indent: p.paragraph_format.first_line_indent=Cm(0)
    return p

def bookmark(p,name):
    global counter
    counter+=1
    b=e('w:bookmarkStart',id=counter,name=name); z=e('w:bookmarkEnd',id=counter)
    p._p.insert(0,b); p._p.append(z)

def heading(title,level=1,record=True,kind='heading'):
    p=para(title,f'Heading {level}' if record else 'Title',WD_ALIGN_PARAGRAPH.CENTER if level==1 else WD_ALIGN_PARAGRAPH.LEFT,
           14 if level==1 else 13,True,indent=False)
    if record:
        key='b'+str(len(index)+len(captions)+1)
        bookmark(p,key)
        index.append(dict(title=title,level=level,key=key,kind=kind))
    return p

def page_number(p):
    r=p.add_run(); r._r.append(e('w:fldChar',fldCharType='begin'))
    ir=e('w:instrText'); ir.text=' PAGE '; r._r.append(ir)
    r._r.append(e('w:fldChar',fldCharType='separate'))
    tr=e('w:t'); tr.text='1'; r._r.append(tr)
    r._r.append(e('w:fldChar',fldCharType='end')); setfont(r,10)

def setup(s,header='',num=None,start=None):
    s.page_width=Cm(21); s.page_height=Cm(29.7)
    s.top_margin=s.bottom_margin=s.right_margin=Cm(2); s.left_margin=Cm(3)
    s.header_distance=s.footer_distance=Cm(1)
    s.header.is_linked_to_previous=False; s.footer.is_linked_to_previous=False
    hp=s.header.paragraphs[0]; hp.paragraph_format.first_line_indent=Cm(0)
    hp.paragraph_format.space_before=hp.paragraph_format.space_after=Pt(0)
    hp.paragraph_format.tab_stops.add_tab_stop(Cm(16),WD_TAB_ALIGNMENT.RIGHT)
    if header:
        setfont(hp.add_run('Đồ án tốt nghiệp Đại học\t'+header),10,italic=True)
        fp=s.footer.paragraphs[0]; fp.paragraph_format.first_line_indent=Cm(0)
        fp.paragraph_format.space_before=fp.paragraph_format.space_after=Pt(0)
        fp.paragraph_format.tab_stops.add_tab_stop(Cm(16),WD_TAB_ALIGNMENT.RIGHT)
        setfont(fp.add_run('Trần Quang Hùng; Vũ Hoàng Quang Dũng; Kiều Anh Quân\t'),10)
        page_number(fp); setfont(fp.add_run('\nLớp D22CQPTUD01-N'),10)
    sect=s._sectPr
    # python-docx copies the previous section's properties, including the cover frame.
    for border in list(sect.findall(qn('w:pgBorders'))): sect.remove(border)
    pn=sect.find(qn('w:pgNumType'))
    if pn is None: pn=e('w:pgNumType'); sect.append(pn)
    pn.attrib.clear()
    if num: pn.set(qn('w:fmt'),num)
    if start is not None: pn.set(qn('w:start'),str(start))

setup(doc.sections[0])
def new_section(header='',num=None,start=None):
    s=doc.add_section(WD_SECTION_START.NEW_PAGE); setup(s,header,num,start); return s

def cover(first=False):
    s=doc.sections[0] if first else new_section()
    for text in ['BỘ KHOA HỌC VÀ CÔNG NGHỆ','HỌC VIỆN CÔNG NGHỆ BƯU CHÍNH VIỄN THÔNG']:
        q=para(text,align=WD_ALIGN_PARAGRAPH.CENTER,size=13,bold=True,indent=False)
        q.paragraph_format.space_after=Pt(4)
    q=para('ĐỒ ÁN',align=WD_ALIGN_PARAGRAPH.CENTER,size=36,bold=True,indent=False)
    q.paragraph_format.space_before=Pt(60); q.paragraph_format.space_after=Pt(0)
    q=para('TỐT NGHIỆP ĐẠI HỌC',align=WD_ALIGN_PARAGRAPH.CENTER,size=36,bold=True,indent=False)
    q.paragraph_format.space_after=Pt(38)
    para('Đề tài:',align=WD_ALIGN_PARAGRAPH.LEFT,size=13,bold=True,indent=False)
    q=para(TITLE,align=WD_ALIGN_PARAGRAPH.CENTER,size=16,bold=True,indent=False)
    q.paragraph_format.space_after=Pt(30)
    para('Giáo viên hướng dẫn: NGUYỄN VĂN SÁU',bold=True,indent=False)
    para('Nhóm sinh viên thực hiện: D29',bold=True,indent=False)
    for sid,name in STUDENTS: para(f'Mã SV: {sid}       Họ và tên: {name.upper()}',indent=False)
    q=para('TP. HỒ CHÍ MINH, NĂM 2026',align=WD_ALIGN_PARAGRAPH.CENTER,bold=True,indent=False)
    q.paragraph_format.space_before=Pt(60)
    # Single plain frame mirrors the supplied cover samples without extra decoration.
    borders=e('w:pgBorders',offsetFrom='page')
    for side in ['top','left','bottom','right']: borders.append(e('w:'+side,val='single',sz='8',space='24',color='000000'))
    s._sectPr.append(borders)

cover(True)
new_section(); para('') # Blank flyleaf required for binding.
cover(False)
new_section()
heading('PHÊ DUYỆT, GIAO NHIỆM VỤ ĐỀ TÀI',record=False)
para('Trang dành để chèn phiếu giao nhiệm vụ chính thức có đầy đủ chữ ký phê duyệt. Phần dưới là thông tin tham chiếu cho bản thảo, không thay thế phiếu đã ký.',italic=True)
para('Tên đề tài: '+TITLE)
para('Giảng viên hướng dẫn: Nguyễn Văn Sáu. Nhóm: D29. Lớp: D22CQPTUD01-N.')
for sid,name in STUDENTS: para(f'{name} - {sid}',indent=False)
para('Ngày giao nhiệm vụ: ...........................................................',indent=False)
para('Ngày hoàn thành theo phiếu được duyệt: ..................................',indent=False)
para('Nội dung và yêu cầu chính thức: đính kèm nguyên bản phiếu được phê duyệt.',indent=False)
para('PHÊ DUYỆT / GIAO NHIỆM VỤ',align=WD_ALIGN_PARAGRAPH.CENTER,bold=True,indent=False)
q=para('(Ký, ghi rõ họ tên và chức danh theo phiếu chính thức)',align=WD_ALIGN_PARAGRAPH.CENTER,italic=True,indent=False)
q.paragraph_format.space_after=Pt(70)

new_section('Lời cảm ơn','lowerRoman',1)
heading('LỜI CẢM ƠN')
para('Nhóm sinh viên D29 xin trân trọng cảm ơn quý thầy cô Học viện Công nghệ Bưu chính Viễn thông đã giảng dạy và cung cấp kiến thức nền tảng để nhóm thực hiện đồ án. Nhóm xin cảm ơn thầy Nguyễn Văn Sáu đã hướng dẫn và góp ý trong quá trình nghiên cứu, xây dựng hệ thống LingoRoad.')
para('Nhóm cảm ơn gia đình, bạn bè và những người đã hỗ trợ quá trình học tập, phát triển và rà soát sản phẩm. Những góp ý về nội dung, trải nghiệm sử dụng và phương pháp trình bày là cơ sở để nhóm tiếp tục hoàn thiện đồ án.')
para('Trong phạm vi thời gian và dữ liệu hiện có, báo cáo vẫn còn những hạn chế được trình bày ở phần đánh giá. Nhóm mong nhận được ý kiến của giảng viên và hội đồng để tiếp tục cải thiện chất lượng nghiên cứu và phần mềm.')
def signature():
    para('TP. Hồ Chí Minh, ngày ...... tháng ...... năm 2026',align=WD_ALIGN_PARAGRAPH.RIGHT,indent=False)
    para('ĐẠI DIỆN NHÓM SINH VIÊN',align=WD_ALIGN_PARAGRAPH.RIGHT,bold=True,indent=False)
    q=para('(Ký và ghi rõ họ tên)',align=WD_ALIGN_PARAGRAPH.RIGHT,italic=True,indent=False)
    q.paragraph_format.space_after=Pt(50)
    para('....................................................',align=WD_ALIGN_PARAGRAPH.RIGHT,indent=False)
signature()
new_section('Lời cam đoan','lowerRoman')
heading('LỜI CAM ĐOAN')
para('Chúng em xin cam đoan rằng đây là đồ án do nhóm sinh viên thực hiện, có sự hỗ trợ từ tập thể giáo viên hướng dẫn. Các nội dung nghiên cứu và kết quả trong đề tài được trình bày trung thực theo nguồn dữ liệu và phạm vi bằng chứng được nêu trong báo cáo. Các nội dung tham khảo đều được dẫn nguồn.')
para('Những số liệu thực nghiệm đã lưu trong dự án được phân biệt với kết quả kiểm tra trực tiếp ở lượt khảo sát. Các hạn chế, kết quả chưa tái lập và phần cần hoàn thiện được trình bày rõ, không thay thế bằng kết luận nghiệm thu chưa được xác nhận.')
para('Nếu bị phát hiện có bất kỳ sự gian lận nào, các thành viên trong nhóm xin hoàn toàn chịu trách nhiệm. Các thành viên rà soát và ký xác nhận nội dung cam đoan trên bản nộp chính thức.')
signature()

# Index placeholders are filled only after all headings/captions have been registered.
new_section('Mục lục','lowerRoman')
heading('MỤC LỤC',record=False)
toc_placeholder=para('')
new_section('Ký hiệu và chữ viết tắt','lowerRoman')
heading('DANH MỤC CÁC KÝ HIỆU VÀ CHỮ VIẾT TẮT')

def table(headers,rows,widths=None):
    t=doc.add_table(rows=1,cols=len(headers)); t.autofit=False
    widths=widths or [100/len(headers)]*len(headers)
    for col,w in zip(t.columns,widths): col.width=Cm(16*w/100)
    for i,txt in enumerate(headers): t.rows[0].cells[i].text=txt
    t.rows[0]._tr.get_or_add_trPr().append(e('w:tblHeader',val='true'))
    for row in rows:
        cells=t.add_row().cells
        for c,txt in zip(cells,row): c.text=str(txt)
    for ri,row in enumerate(t.rows):
        row._tr.get_or_add_trPr().append(e('w:cantSplit'))
        for ci,c in enumerate(row.cells):
            c.width=Cm(16*widths[ci]/100)
            tcpr=c._tc.get_or_add_tcPr()
            borders=e('w:tcBorders')
            for side in ['top','left','bottom','right']: borders.append(e('w:'+side,val='single',sz=4,color='888888'))
            tcpr.append(borders)
            margins=e('w:tcMar')
            for side in ['top','bottom']: margins.append(e('w:'+side,w=65,type='dxa'))
            for side in ['left','right']: margins.append(e('w:'+side,w=85,type='dxa'))
            tcpr.append(margins)
            if ri==0: tcpr.append(e('w:shd',fill='EFEFEF'))
            for q in c.paragraphs:
                q.alignment=WD_ALIGN_PARAGRAPH.LEFT
                pf=q.paragraph_format; pf.first_line_indent=Cm(0); pf.space_before=pf.space_after=Pt(3); pf.line_spacing=1.1
                pf.keep_with_next=(ri==0)
                for r in q.runs: setfont(r,12,ri==0)
    return t

abbr=[
['AI','Artificial Intelligence','Trí tuệ nhân tạo'],['API','Application Programming Interface','Giao diện lập trình ứng dụng'],
['AUC','Area Under the ROC Curve','Diện tích dưới đường cong ROC'],['AWE','Automated Writing Evaluation','Đánh giá bài viết tự động'],
['CAT','Computerized Adaptive Testing','Kiểm tra thích ứng trên máy tính'],['CEFR','Common European Framework of Reference for Languages','Khung tham chiếu trình độ ngôn ngữ chung châu Âu'],
['CI/CD','Continuous Integration / Continuous Delivery','Tích hợp liên tục / chuyển giao liên tục'],['CMS','Content Management System','Hệ thống quản trị nội dung'],
['DAG','Directed Acyclic Graph','Đồ thị có hướng không chu trình'],['DKT','Deep Knowledge Tracing','Theo dõi tri thức sâu'],
['DKVMN','Dynamic Key-Value Memory Networks','Mạng bộ nhớ khóa - giá trị động'],['DTO','Data Transfer Object','Đối tượng truyền dữ liệu'],
['EAP','Expected A Posteriori','Ước lượng kỳ vọng hậu nghiệm'],['E2E','End-to-End','Kiểm thử toàn luồng'],
['FSRS','Free Spaced Repetition Scheduler','Bộ lập lịch ôn tập ngắt quãng'],['IRT','Item Response Theory','Lý thuyết đáp ứng câu hỏi'],
['JWT','JSON Web Token','Chuỗi xác thực định danh JSON'],['KT','Knowledge Tracing','Theo dõi tri thức'],
['LLM','Large Language Model','Mô hình ngôn ngữ lớn'],['LSTM','Long Short-Term Memory','Mạng bộ nhớ dài - ngắn hạn'],
['MCQ','Multiple-Choice Question','Câu hỏi trắc nghiệm'],['ML','Machine Learning','Học máy'],
['RMSE','Root Mean Square Error','Căn sai số bình phương trung bình'],['SE','Standard Error','Sai số chuẩn'],
['UI/UX','User Interface / User Experience','Giao diện / trải nghiệm người dùng'],['WebRTC','Web Real-Time Communication','Giao tiếp thời gian thực trên web']]
table(['Ký hiệu','Cụm từ đầy đủ','Nghĩa tiếng Việt'],sorted(abbr),[17,43,40])
para('Ký hiệu toán học: θ là năng lực tiềm ẩn; a, b, c là tham số IRT; r là phản hồi đúng/sai; h là trạng thái ẩn; p̂ là xác suất dự đoán. Các chỉ số TV, EN và W trong ngoặc vuông dẫn tới tài liệu tiếng Việt, tiếng Anh và website ở cuối báo cáo.',indent=False)

new_section('Danh mục bảng, sơ đồ, hình vẽ','lowerRoman')
heading('DANH MỤC CÁC BẢNG, SƠ ĐỒ, HÌNH VẼ')
list_placeholder=para('')

def caption(title,kind):
    q=para(title,align=WD_ALIGN_PARAGRAPH.CENTER,size=12,bold=True,indent=False)
    q.paragraph_format.keep_with_next=True
    key='c'+str(len(captions)+1); bookmark(q,key)
    captions.append(dict(title=title,key=key,kind=kind))
    return q

def mathrun(text):
    r=OxmlElement('m:r'); rp=e('w:rPr'); rp.append(e('w:rFonts',ascii=FONT,hAnsi=FONT)); rp.append(e('w:sz',val='26')); r.append(rp)
    t=OxmlElement('m:t'); t.text=text; r.append(t); return r
def mathseq(*parts):
    return [mathrun(x) if isinstance(x,str) else x for x in parts]
def matharg(tag,parts):
    x=OxmlElement('m:'+tag)
    for p in parts: x.append(p)
    return x
def msub(base,sub):
    x=OxmlElement('m:sSub'); x.append(matharg('e',mathseq(base))); x.append(matharg('sub',mathseq(sub))); return x
def msup(base,sup):
    x=OxmlElement('m:sSup'); x.append(matharg('e',mathseq(base))); x.append(matharg('sup',mathseq(sup))); return x
def frac(num,den):
    x=OxmlElement('m:f'); x.append(matharg('num',mathseq(*num))); x.append(matharg('den',mathseq(*den))); return x
def power(base,sup):
    x=OxmlElement('m:sSup'); x.append(matharg('e',mathseq(*base))); x.append(matharg('sup',mathseq(*sup))); return x
def equation_parts(number):
    P=lambda:msub('P','i'); C=lambda:msub('c','i'); A=lambda:msub('a','i'); B=lambda:msub('b','i')
    formulas={
      '2.1':lambda:mathseq(P(),'(θ) = ',C(),' + ',frac(['1 − ',C()],['1 + exp(−',A(),'(θ − ',B(),'))'])),
      '2.2':lambda:mathseq(msub('w','k'),' ∝ exp(−',frac([msup('θ','2')],['2']),') ∏',power([msub('P','j'),'(',msub('θ','k'),')'],[msub('r','j')]),power(['(1 − ',msub('P','j'),'(',msub('θ','k'),'))'],['1 − ',msub('r','j')])),
      '2.3':lambda:mathseq(msub('π','k'),' = ',frac([msub('w','k')],['∑',msub('w','l')]),';     θ̂ = ∑',msub('θ','k'),' ',msub('π','k')),
      '2.4':lambda:mathseq('SE = √(∑(',msub('θ','k'),' − θ̂)² ',msub('π','k'),')'),
      '2.5':lambda:mathseq(msub('I','i'),'(θ) = ',msup(A(),'2'),power(['[',frac([P(),'(θ) − ',C()],['1 − ',C()]),']'],['2']),frac(['1 − ',P(),'(θ)'],[P(),'(θ)'])),
      '2.6':lambda:mathseq('i* = arg max Iᵢ(θ̂),    i ∈ C (chưa làm)'),
      '2.7':lambda:mathseq(msub('h','t'),' = LSTM(',msub('E','q'),'(',msub('q','t−1'),') + ',msub('E','r'),'(',msub('r','t−1'),'), ',msub('h','t−1'),')'),
      '2.8':lambda:mathseq(msub('p̂','t'),' = sigmoid(MLP([',msub('h','t'),'; ',msub('E','q'),'(',msub('q','t'),')]))'),
      '4.1':lambda:mathseq(msub('T','hoạt động'),' = độ dài( ⋃ⱼ [',msub('s','j'),', ',msub('e','j'),') )')
    }
    return formulas[number]()

def render_blocks(blocks):
    for b in blocks:
        kind=b['type']
        if kind=='p': para(b['text'])
        elif kind in ['h2','h3']:
            heading(b['number']+' '+b['title'],2 if kind=='h2' else 3)
        elif kind=='table':
            caption('Bảng '+b['number']+'. '+b['caption'],'table')
            table(b['headers'],b['rows'],b.get('widths'))
            para(b['source'],align=WD_ALIGN_PARAGRAPH.LEFT,size=12,italic=True,indent=False)
        elif kind=='figure':
            path=ROOT/b['asset'] if (ROOT/b['asset']).exists() else REPO/'docs/thesis/assets'/b['asset']
            im=Image.open(path); ratio=im.height/im.width
            width=min(b['width'],15/ratio)
            q=para(align=WD_ALIGN_PARAGRAPH.CENTER,indent=False)
            q.paragraph_format.keep_with_next=True
            q.add_run().add_picture(str(path),width=Cm(width))
            caption('Hình '+b['number']+'. '+b['caption'],'figure')
            para(b['source'],align=WD_ALIGN_PARAGRAPH.CENTER,size=12,italic=True,indent=False)
        elif kind=='formula':
            q=para(align=WD_ALIGN_PARAGRAPH.LEFT,indent=False)
            q.paragraph_format.tab_stops.add_tab_stop(Cm(16),WD_TAB_ALIGNMENT.RIGHT)
            om=OxmlElement('m:oMath')
            for part in equation_parts(b['number']): om.append(part)
            q._p.append(om)
            setfont(q.add_run('\t('+b['number']+')'),13)

for i,s in enumerate(SECTIONS):
    new_section(s['header'],'decimal',1 if i==0 else None)
    heading(s['title']); render_blocks(s['blocks'])

new_section('Tài liệu tham khảo','decimal')
heading('DANH MỤC TÀI LIỆU THAM KHẢO')
def link(p,text,url):
    hyperlink=e('w:hyperlink')
    hyperlink.set(qn('r:id'),p.part.relate_to(url,RT.HYPERLINK,is_external=True))
    run=OxmlElement('w:r'); rp=OxmlElement('w:rPr')
    rp.append(e('w:rFonts',ascii=FONT,hAnsi=FONT)); rp.append(e('w:sz',val=26)); rp.append(e('w:u',val='single'))
    run.append(rp); t=e('w:t'); t.text=text; run.append(t); hyperlink.append(run); p._p.append(hyperlink)
for group,items in REFERENCES.items():
    para(group,bold=True,indent=False).paragraph_format.keep_with_next=True
    for item in items:
        q=para(item[0]+' '+item[1],indent=False)
        if len(item)>2:
            q.add_run(' '); link(q,'Nguồn trực tuyến',item[2])
        q.paragraph_format.space_after=Pt(6)

new_section('Phụ lục','decimal')
heading(APPENDIX['title']); render_blocks(APPENDIX['blocks'])

def norm(t): return re.sub(r'\s+','',unicodedata.normalize('NFC',t))
def roman(n):
    out=''
    for v,t in [(1000,'m'),(900,'cm'),(500,'d'),(400,'cd'),(100,'c'),(90,'xc'),(50,'l'),(40,'xl'),(10,'x'),(9,'ix'),(5,'v'),(4,'iv'),(1,'i')]:
        while n>=v: out+=t; n-=v
    return out
parser=argparse.ArgumentParser(); parser.add_argument('--pdf'); args=parser.parse_args()
pagemap={}
if args.pdf:
    from pypdf import PdfReader
    pdf=PdfReader(args.pdf); texts=[p.extract_text() for p in pdf.pages]
    # Body headings are matched after front matter to exclude the cached TOC itself.
    body_start=next(i for i,t in enumerate(texts) if any(line.strip()=='MỞ ĐẦU' for line in t.splitlines()) and 'Người tự học tiếng Anh' in t)
    roman_start=next(i for i,t in enumerate(texts) if 'Nhóm sinh viên D29 xin' in t)
    for item in index+captions:
        title=norm(item['title']); begin=0 if item['title'] in ['LỜI CẢM ƠN','LỜI CAM ĐOAN','DANH MỤC CÁC KÝ HIỆU VÀ CHỮ VIẾT TẮT','DANH MỤC CÁC BẢNG, SƠ ĐỒ, HÌNH VẼ'] else body_start
        matches=[]
        for i in range(begin,len(texts)):
            text=norm(texts[i])
            if title in text: matches.append(i)
        if not matches: raise ValueError('Không định vị được: '+item['title'])
        # Front headings also appear in TOC; exact body text discriminates acknowledgement/pledge.
        if item['title']=='LỜI CẢM ƠN': hit=roman_start
        elif item['title']=='LỜI CAM ĐOAN': hit=roman_start+1
        elif item['title'].startswith('DANH MỤC CÁC KÝ HIỆU'):
            hit=next(i for i in matches if i>roman_start+1 and 'Artificial Intelligence' in texts[i])
        elif item['title'].startswith('DANH MỤC CÁC BẢNG'):
            hit=max(i for i in matches if i<body_start)
            # The last page may repeat a running header; find exact heading line.
            hit=next((i for i in matches if i>roman_start+1 and any(norm(l)==title for l in texts[i].splitlines())),hit)
        else: hit=matches[0]
        pagemap[item['key']]=roman(hit-roman_start+1) if hit<body_start else str(hit-body_start+1)
    (ROOT/'page-map.json').write_text(json.dumps(pagemap,ensure_ascii=False,indent=2),encoding='utf-8')

def index_row(item):
    q=doc.add_paragraph(); q.paragraph_format.first_line_indent=Cm(0)
    q.paragraph_format.left_indent=Cm(0.45 if item.get('level',1)>1 else 0)
    q.paragraph_format.space_before=Pt(2); q.paragraph_format.space_after=Pt(2); q.paragraph_format.line_spacing=1.1
    q.paragraph_format.tab_stops.add_tab_stop(Cm(16-(0.45 if item.get('level',1)>1 else 0)),WD_TAB_ALIGNMENT.RIGHT,WD_TAB_LEADER.DOTS)
    hyperlink=e('w:hyperlink',anchor=item['key'])
    r=e('w:r'); rp=e('w:rPr'); rp.append(e('w:rFonts',ascii=FONT,hAnsi=FONT)); rp.append(e('w:sz',val='24'))
    if item.get('level')==1: rp.append(e('w:b'))
    r.append(rp); tt=e('w:t'); tt.text=item['title']; r.append(tt); hyperlink.append(r); q._p.append(hyperlink)
    setfont(q.add_run('\t'+pagemap.get(item['key'],'')),12)
    return q

toc_items=[x for x in index if x['level']<=2]
toc_nodes=[]
for item in toc_items:
    q=index_row(item); toc_placeholder._p.addprevious(q._p); toc_nodes.append(q._p)
# Native TOC field contains the populated, paginated cache; Word can regenerate after edits.
begin=e('w:r'); begin.append(e('w:fldChar',fldCharType='begin',dirty='false'))
instruction=e('w:r'); instr=e('w:instrText'); instr.text=' TOC \\o "1-2" \\h \\z \\u '; instruction.append(instr)
separator=e('w:r'); separator.append(e('w:fldChar',fldCharType='separate'))
for node in [separator,instruction,begin]: toc_nodes[0].insert(0,node)
end=e('w:r'); end.append(e('w:fldChar',fldCharType='end')); toc_nodes[-1].append(end)
toc_placeholder._p.getparent().remove(toc_placeholder._p)
for item in captions:
    q=index_row(item); list_placeholder._p.addprevious(q._p)
list_placeholder._p.getparent().remove(list_placeholder._p)

doc.core_properties.title=TITLE
doc.core_properties.author='Nhóm D29'
doc.core_properties.subject='Bản thảo đồ án LingoRoad đối chiếu ngày 05/12/2026'
doc.core_properties.comments='Bản chỉnh sửa; cần phiếu giao nhiệm vụ và chữ ký thật trước khi nộp.'
doc.save(OUT)
(ROOT/'outline.json').write_text(json.dumps({'index':index,'captions':captions},ensure_ascii=False,indent=2),encoding='utf-8')
print(json.dumps({'output':str(OUT),'headings':len(index),'tables':sum(c['kind']=='table' for c in captions),'figures':sum(c['kind']=='figure' for c in captions),'mapped':len(pagemap)},ensure_ascii=False))
