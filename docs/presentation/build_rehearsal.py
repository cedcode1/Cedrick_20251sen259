# IRAKOZE PEACE CEDRICK | 20251SEN259 | Monday Group I | ABANYERONDO
# Rehearsal deck: embed actual repository assets; never fabricate execution evidence.
from pathlib import Path
import tempfile, zipfile
import fitz
from PIL import Image, ImageChops
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.shapes import MSO_SHAPE
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'docs/presentation/ABANYERONDO_Phase7_REHEARSAL_WITH_EVIDENCE.pptx'
C={'navy':'10253A','teal':'007E83','ink':'1B3549','muted':'4D6878','bg':'F5F8FA','white':'FFFFFF','line':'D6E2E8','pale':'EAF4F3'}
p=Presentation(); p.slide_width=Inches(13.333333); p.slide_height=Inches(7.5)
p.core_properties.title='ABANYERONDO | Phase VII rehearsal with repository evidence'
p.core_properties.subject='Student rehearsal; missing final evidence explicitly pending'
p.core_properties.author='ABANYERONDO — student rehearsal'
def color(k): return RGBColor.from_string(C.get(k,k))
def text(s,t,x,y,w,h,sz=19,bold=False,fg='ink',align=PP_ALIGN.LEFT,anchor=MSO_ANCHOR.TOP,link=None):
    sh=s.shapes.add_textbox(Inches(x),Inches(y),Inches(w),Inches(h)); tf=sh.text_frame
    tf.clear(); tf.margin_left=tf.margin_right=tf.margin_top=tf.margin_bottom=0; tf.word_wrap=True; tf.vertical_anchor=anchor
    for i,line in enumerate(t.split('\n')):
        par=tf.paragraphs[0] if i==0 else tf.add_paragraph()
        par.alignment=align; par.space_after=Pt(4); par.space_before=Pt(0)
        run=par.add_run(); run.text=line; run.font.name='Aptos'; run.font.size=Pt(sz); run.font.bold=bold; run.font.color.rgb=color(fg)
        if link: run.hyperlink.address=link
    return sh
def box(s,x,y,w,h,fill='white',line='line'):
    sh=s.shapes.add_shape(MSO_SHAPE.RECTANGLE,Inches(x),Inches(y),Inches(w),Inches(h))
    sh.fill.solid(); sh.fill.fore_color.rgb=color(fill); sh.line.color.rgb=color(line); sh.line.width=Pt(.8)
    return sh
def base(n,title):
    s=p.slides.add_slide(p.slide_layouts[6]); s.background.fill.solid();s.background.fill.fore_color.rgb=color('bg')
    box(s,0,0,13.333,.14,'teal','teal'); text(s,'PHASE VII  •  REHEARSAL WITH REPOSITORY EVIDENCE',.55,.34,12,.3,11,True,'teal')
    text(s,title,.55,.83,12.23,.69,30,True,'navy')
    box(s,.55,6.88,12.23,.012,'line','line')
    text(s,'ABANYERONDO   /   IRAKOZE PEACE CEDRICK   /   20251SEN259',.55,7.02,11,.25,9,False,'muted')
    text(s,f'{n} / 10',11.7,7.01,1.08,.25,10,False,'muted',PP_ALIGN.RIGHT)
    return s
def card(s,x,y,w,h,head,body,sz=18):
    box(s,x,y,w,h);text(s,head,x+.2,y+.18,w-.4,.48,21,True,'teal');text(s,body,x+.2,y+.79,w-.4,h-.96,sz)
def img(s,path,x,y,w,h,alt):
    path=Path(path)
    with Image.open(path) as im:
        iw,ih=im.size
    k=min(w/iw,h/ih); dw,dh=iw*k,ih*k
    pic=s.shapes.add_picture(str(path), Inches(x+(w-dw)/2), Inches(y+(h-dh)/2),width=Inches(dw),height=Inches(dh))
    pic._element.nvPicPr.cNvPr.set('descr',alt)
    print('Embedded',path.name,iw,ih,alt)
    return pic
def caption(s,t,x,y,w,h=.36):
    text(s,t,x,y,w,h,11,False,'muted')
def cropped(source,dest,frac):
    with Image.open(source) as im:
        w,h=im.size
        im.crop(tuple(round(v*d) for v,d in zip(frac,(w,h,w,h)))).save(dest)
def render_diagram(src,dir):
    doc=fitz.open(src)
    if len(doc)!=1:
        print('Business-process PDF pages:',len(doc),'— use first page on slide, source link remains available.')
    page=doc[0]; pix=page.get_pixmap(matrix=fitz.Matrix(2.5,2.5),alpha=False)
    out=dir/'business_process.png';pix.save(out)
    # Trim empty exterior paper only; retain every printed lane/label and a small white margin.
    with Image.open(out) as im:
        rgb=im.convert('RGB'); delta=ImageChops.difference(rgb,Image.new('RGB',rgb.size,'white')).convert('L')
        bounds=delta.point(lambda v:255 if v>35 else 0).getbbox()
        if bounds:
            a,b,c,d=bounds;pad=20
            rgb.crop((max(0,a-pad),max(0,b-pad),min(rgb.width,c+pad),min(rgb.height,d+pad))).save(out)
    doc.close();return out
assets=ROOT/'screenshots'
with tempfile.TemporaryDirectory() as tmp:
    tmp=Path(tmp)
    business=render_diagram(ROOT/'docs/Business_process/Business_Process_Diagram.pdf',tmp)
    citizen=tmp/'verified_contact_crop.png';cropped(assets/'phase4_client_06_verified_contact.png',citizen,(.17,.43,.86,.98))
    roles=tmp/'roles_crop.png';cropped(assets/'phase5_sql_11_roles_targets.png',roles,(0,.06,.975,.64))
    integrity=tmp/'integrity_crop.png';cropped(assets/'phase5_sql_15_integrity.png',integrity,(0,.06,.98,.75))
    s=base(1,'ABANYERONDO')
    box(s,.55,1.76,12.23,2.56,'navy','navy')
    text(s,'Community Security Availability\nand Emergency Assistance System',.88,2.03,11.55,1.4,34,True,'white')
    text(s,'Oracle 21c  •  PL/SQL  •  Live web innovation',.9,3.56,11.5,.42,19,False,'B7E4E5')
    text(s,'IRAKOZE PEACE CEDRICK  |  20251SEN259  |  Monday Group I',.61,4.65,12,.45,20,True)
    text(s,'Instructor: Eric Maniraguha  •  Adventist University of Central Africa',.61,5.23,12,.38,16)
    text(s,'github.com/cedcode1/Cedrick_20251sen259',.61,5.75,12,.37,16,False,'teal',link='https://github.com/cedcode1/Cedrick_20251sen259')
    text(s,'Rehearsal: verify on your own PDB before submission.',.61,6.26,12,.36,13,False,'muted')
    s=base(2,'Problem: scheduled does not mean available')
    card(s,.55,1.76,4,3.72,'Citizen','A person seeking assistance may not know which local duty contact is currently verified.')
    card(s,4.67,1.76,4,3.72,'Authority','Personnel status, patrol coverage, approval and actual attendance must be reconciled.')
    card(s,8.79,1.76,4,3.72,'Risk','An outdated schedule can misrepresent who is available. No synthetic contact is a real responder.')
    text(s,'Explain the original problem without inventing incidents.',.58,5.85,12,.54,17,False,'muted')
    s=base(3,'Solution: a verified duty directory')
    card(s,.55,1.78,4,3.72,'1. Staff records','Simulated external snapshots and events establish eligibility and authorized geography.')
    card(s,4.67,1.78,4,3.72,'2. Duty workflow','Oracle proposes assignments. Supervisor approval and confirmed attendance are independent.')
    card(s,8.79,1.78,4,3.72,'3. Citizen search','Saved or selected area → eligible, fresh, checked-in contact or official 112 fallback.')
    text(s,'Business decisions remain inside Oracle PL/SQL.',.58,5.83,12,.46,20,True,'teal')
    s=base(4,'Data and normalized database design')
    text(s,'NISR-attributed 2019  •  CC BY 4.0  •  5 JSON files  •  3,071,434 bytes  •  17,409 geographic units',.57,1.58,12.2,.45,16,True,'teal')
    box(s,.55,2.1,12.23,4.33)
    img(s,ROOT/'docs/design/erd.png',.66,2.17,12,4.16,'Original Phase IV full physical ERD from docs/design/erd.png, 20 core tables')
    caption(s,'Original Phase IV ERD: 20 core tables, 26 FKs; Phase V/VI extensions documented separately. Open source image to zoom.',.57,6.48,12.2)
    s=base(5,'Business process: citizen-first workflow')
    # Portrait swimlane: show two enlarged, overlapping excerpts in the original reading order.
    # The source PDF remains available for a complete zoomable view.
    top=tmp/'business_top.png'; bottom=tmp/'business_bottom.png'
    cropped(business,top,(0,0,1,.54)); cropped(business,bottom,(0,.46,1,1))
    text(s,'Original Phase I swimlane  •  read left panel first, then right (overlap preserves the transition)',.58,1.53,12.15,.34,14,True,'teal')
    for x,asset,label in ((.55,top,'1  |  Upper portion'),(6.76,bottom,'2  |  Lower portion')):
        box(s,x,1.93,6.02,4.53)
        text(s,label,x+.14,2.02,5.74,.28,12,True,'teal')
        img(s,asset,x+.15,2.33,5.72,4.02,'Original Phase I swimlane — '+label+'; 8% overlap')
    caption(s,'Eligibility → approval → confirmed presence → fresh approved channel. Original source PDF in docs/Business_process/.',.58,6.53,12.2,.31)
    s=base(6,'PL/SQL approach')
    card(s,.55,1.75,6,2.24,'Procedures and functions','Enroll one; prepare plan; confirm attendance; release duty. Eligibility, coverage, contact count and minutes left.',17)
    card(s,6.76,1.75,6.03,2.24,'Packages','PKG_P5_PERSONNEL_INTAKE: cursor, BULK COLLECT, FORALL. Roster/workflow packages enforce lifecycle.',17)
    card(s,.55,4.18,6,2.18,'Transactions','Caller controls COMMIT; SAVEPOINT and rollback protect partial failures.',17)
    card(s,6.76,4.18,6.03,2.18,'Analytics','ROW_NUMBER, LAG, SUM OVER, DENSE_RANK. Demonstrate one actual procedure and function.',17)
    s=base(7,'Triggers, security and auditing')
    card(s,.55,1.75,4.65,2.23,'Database rule','Ordinary employee DML denied weekdays or stored holidays; simple and compound triggers. Privileged role scope documented.',16)
    card(s,.55,4.13,4.65,2.43,'Security and audit','Least privilege; bound SQL values; CSRF; signed feeds. Denial audit survives rollback. Phase VI actual denial and TKPROF still pending.',16)
    box(s,5.37,1.75,7.41,4.81)
    text(s,'Existing Phase V role enforcement (14 Dec 2026)',5.56,1.93,7.04,.45,16,True,'teal')
    img(s,roles,5.57,2.43,7.0,3.53,'Historical Phase V Oracle role-denial test screenshot, cropped to output; not Phase VI weekday evidence')
    caption(s,'Historical role-denial evidence only. Add actual Phase VI calendar denial + audit after local run.',5.57,6.06,7.0,.4)
    s=base(8,'Innovation: switch to the live system')
    card(s,.55,1.75,4.13,4.75,'Authority • port 3001','Import staff, configure coverage and shift. Show proposed duty, approval and independent attendance.\n\nCitizen • port 3000\nShow verified synthetic contact, release or fallback, saved home and alternate area.',16)
    box(s,4.85,1.75,7.93,4.75)
    text(s,'Citizen site — historical live result',5.02,1.92,7.59,.48,19,True,'teal')
    img(s,citizen,5.02,2.46,7.59,3.47,'Actual Phase IV browser verified contact for Gihanga, 9 Dec 2026, crop excludes browser chrome')
    caption(s,'Gihanga • 9 Dec 2026 • synthetic test only. Switch to both running sites during defence.',5.02,6.01,7.59,.39)
    s=base(9,'Results and data pipeline')
    pipeline=ROOT/'docs/pipeline/data_pipeline.png'
    box(s,.55,1.75,8.32,4.85,'white','line')
    if pipeline.is_file():
        img(s,pipeline,.71,1.94,8,4.37,'Student-supplied pipeline diagram from docs/pipeline/data_pipeline.png')
        caption(s,'Owner pipeline: raw source through final result.',.71,6.36,8,.2)
    else:
        text(s,'Data pipeline — owner drawing pending',.78,1.95,7.86,.52,20,True,'teal')
        text(s,'1  Source: five geographic JSON files\n2  Quality and 3NF design\n3  Oracle PDB and tablespaces\n4  Staging, cleaning and loading\n5  PL/SQL business logic\n6  Rules, security and auditing\n7  Oracle-connected web innovation\n8  Verified contacts and emergency fallback',.85,2.66,7.68,3.12,16)
        caption(s,'Draw and export your own required diagram to docs/pipeline/data_pipeline.png.',.85,6.06,7.65,.36)
    box(s,9.04,1.75,3.74,4.85)
    text(s,'Verified Phase V baseline',9.21,1.93,3.4,.65,17,True,'teal')
    text(s,'17,409 geographic units\n14,816 villages',9.21,2.63,3.4,.8,17,True)
    img(s,integrity,9.21,3.52,3.4,2.32,'Historical Phase V integrity screenshot, 14 Dec 2026, cropped; not Phase VI acceptance')
    caption(s,'Phase V, 14 Dec. Final Phase VI and national import results pending.',9.21,5.95,3.4,.54)
    s=base(10,'Conclusion and future work')
    card(s,.55,1.75,6,3.76,'Documented challenges','Repeated village names; 2019 geography; freshness and attendance; reliable rollback and recovery. Explain your actual experience.')
    card(s,6.76,1.75,6.03,3.76,'Future work','Current authorized geographic data, official authenticated feeds, production identity/security and measured scale.')
    text(s,'Present actual final results and your own feedback. Be ready to rerun or explain the code.',.58,5.88,12,.62,18,True,'teal')
    p.save(OUT)
with zipfile.ZipFile(OUT) as z:
    assert z.testzip() is None
    assert len([x for x in z.namelist() if x.startswith('ppt/slides/slide') and x.endswith('.xml') and '/_rels/' not in x])==10
check=Presentation(OUT)
assert len(check.slides)==10
for slide_idx in (3,4,6,7,8):
    assert any(sh.shape_type==13 for sh in check.slides[slide_idx].shapes),slide_idx+1
print('PASS: 10 slides, original ERD/process and 3 historical evidence pictures embedded; validated PPTX package:',OUT)
