from PIL import Image
def sheet(name, rows, scale=1.0):
    rr=[]
    for files in rows:
        ims=[Image.open(f+'.png') for f in files]
        ims=[i.resize((int(i.width*scale),int(i.height*scale)), Image.LANCZOS) for i in ims]
        w=sum(i.width for i in ims)+8*(len(ims)-1); h=max(i.height for i in ims)
        o=Image.new('RGB',(w,h),(60,60,70)); x=0
        for i in ims: o.paste(i,(x,0)); x+=i.width+8
        rr.append(o)
    w=max(o.width for o in rr); h=sum(o.height for o in rr)+8*(len(rr)-1)
    o=Image.new('RGB',(w,h),(60,60,70)); y=0
    for r in rr: o.paste(r,(0,y)); y+=r.height+8
    o.save('sheet_'+name+'.png'); print(name,o.size)
sheet('retroid1',[['osc_retroid','filter_retroid','env_retroid'],['motion_retroid','rec_retroid','fx_retroid'],['menu_retroid','knob_dialog_retroid','wav_result_retroid']],0.42)
sheet('side1',[['osc_sideways','rec_sideways'],['env_sideways','knob_dialog_sideways'],['wav_sideways','menu_sideways']],0.5)
sheet('desk1',[['osc_desktop'],['rec_desktop']],1)
sheet('big1',[['big_text_main_phone','big_text_env_phone','big_text_motion_phone','big_text_rec_phone']],0.5)
sheet('big2',[['big_text_main_retroid','big_text_env_retroid'],['big_text_motion_retroid','big_text_rec_retroid'],['big_text_main_sideways','big_text_rec_sideways']],0.5)
