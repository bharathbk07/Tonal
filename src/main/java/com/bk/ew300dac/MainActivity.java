package com.bk.ew300dac;

import android.app.*;
import android.content.*;
import android.content.res.ColorStateList;
import android.graphics.*;
import android.graphics.drawable.*;
import android.hardware.usb.*;
import android.os.*;
import android.text.*;
import android.view.*;
import android.widget.*;
import java.util.*;
import java.util.concurrent.*;

/** Contour Studio: native views, local profiles, explicit USB transactions. */
public final class MainActivity extends Activity {
    private static final String USB_ACCESS="com.bk.ew300dac.USB_PERMISSION";
    private int BG,CARD,SOFT,INK,MUTED,ACC,AMBER,TONAL,OUTLINE,GOOD,GOOD_BG,ON_ACC;
    private boolean dark;
    private UsbManager usb; private android.content.SharedPreferences db;
    private final ExecutorService io=Executors.newSingleThreadExecutor();
    private volatile boolean busy=false; private boolean tested=false,qualified=false,receiver=false;
    private volatile Protocol.Snapshot latest;private volatile String key;
    private String connectedDevice;
    private String lastStatus="Read DAC to get its settings.";
    private boolean statusOk=true;
    private Protocol.Band[] draft=Presets.bands(0);
    private int selectedBand=0,selectedPreset=0,selectedTab=0,category=0;
    private String draftName="Flat";
    private byte[] originalOverlay;
    private boolean showOriginal=false,wideScale=false,viewReady=false,filling=false,diagnostics=false;
    private LinearLayout root,tuneSection,profilesSection,deviceSection,diagnosticSection,footer,nav,profileFooter,profileList;
    private ScrollView sc;
    private TextView toolbarTitle,tuneConnection,deviceConnection,state,stateDetail,diagState,diagStatus,rangeResult,actionHint,previewNotice,libraryCount,searchLabel;
    private TextView[] metrics=new TextView[3],bandValues=new TextView[3],diagValues=new TextView[4];
    private Button read,test,range,apply,choosePreset,compareOriginal,scaleButton,editBand,backup,profileExport,profileImport,profileSave;
    private ImageButton backButton,moreButton;
    private final Button[] bandButtons=new Button[5],catButtons=new Button[3];
    private final LinearLayout[] navItems=new LinearLayout[3];
    private final ImageView[] navGlyphs=new ImageView[3];
    private final TextView[] navLabels=new TextView[3];
    private EditText search;
    private String filter="";
    private Plot plot;
    private Dialog bandDialog;
    private SeekBar[] sheetSliders;
    private TextView[] sheetValues;
    private TextView sheetTitle;
    private final String[] descriptions={"No added EQ","Sub-bass weight","Punchy low end","Rich · Smooth · Natural","Lows & highs","Clear voices","Everyday energy","Guitars & drums","Open & detailed","Relaxed upper range","Spacious tone · EQ only","Deep bass and dialogue","Energetic bass","Live-recording presence","Forward voices","Vintage radio coloration","Soft upper frequencies","Air and presence · EQ only","Reduced bass, clearer presence · EQ only"};
    private final String[] presetIcons={"flat","bass","punch","wave","vshape","vocals","pop","rock","classical","soft","layers","film","club","live","vocals","retro","moon","air","game"};
    private final BroadcastReceiver rx=new BroadcastReceiver(){@Override public void onReceive(Context c,Intent i){
        if(USB_ACCESS.equals(i.getAction())){
            UsbDevice d=i.getParcelableExtra(UsbManager.EXTRA_DEVICE);
            if(i.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED,false)&&Hardware.isTarget(d)&&usb.hasPermission(d))run("read",d,null);
            else{busy=false;show("USB access not granted",false);buttons();}
        }else if(UsbManager.ACTION_USB_DEVICE_DETACHED.equals(i.getAction())){
            UsbDevice d=i.getParcelableExtra(UsbManager.EXTRA_DEVICE);
            if(d!=null&&d.getDeviceName().equals(connectedDevice)){latest=null;key=null;tested=false;qualified=false;originalOverlay=null;showOriginal=false;show("USB disconnected. Read again after reconnecting.",false);updateVisual();}
            buttons();
        }else buttons();
    }};
    private int dp(float x){return Math.max(1,(int)(getResources().getDisplayMetrics().density*x+.5));}
    private void palette(){
        String t=db.getString("ui.theme","system");
        dark="dark".equals(t)||("system".equals(t)&&(getResources().getConfiguration().uiMode&android.content.res.Configuration.UI_MODE_NIGHT_MASK)==android.content.res.Configuration.UI_MODE_NIGHT_YES);
        BG=dark?0xff171817:0xfffbfaf7; CARD=dark?0xff222423:0xfff2f0eb; SOFT=dark?0xff2d302f:0xffe9e6de;
        INK=dark?0xffeae8df:0xff24231f; MUTED=dark?0xffb4b1a7:0xff6a665d;
        ACC=dark?0xffddbb87:0xff76562d; AMBER=dark?0xffffc091:0xff965226;
        TONAL=dark?0xff493d2c:0xfff1e2cd; OUTLINE=dark?0xff4e514b:0xffcec9bd;
        GOOD=dark?0xff9cd4af:0xff30684f;GOOD_BG=dark?0xff243c2d:0xffe4f2e9;ON_ACC=dark?0xff392713:0xffffffff;
        if(Build.VERSION.SDK_INT>=31&&db.getBoolean("ui.wallpaper",false)){
            ACC=getColor(dark?android.R.color.system_accent1_200:android.R.color.system_accent1_700);
            TONAL=getColor(dark?android.R.color.system_accent1_800:android.R.color.system_accent1_100);
        }
    }
    private TextView txt(String s,int size,int color){TextView t=new TextView(this);t.setText(s);t.setTextSize(size);t.setTextColor(color);t.setIncludeFontPadding(true);return t;}
    private LinearLayout col(){LinearLayout l=new LinearLayout(this);l.setOrientation(LinearLayout.VERTICAL);return l;}
    private LinearLayout row(){LinearLayout l=new LinearLayout(this);l.setOrientation(LinearLayout.HORIZONTAL);l.setGravity(Gravity.CENTER_VERTICAL);return l;}
    private void gap(LinearLayout l,int n){View v=new View(this);l.addView(v,new LinearLayout.LayoutParams(1,dp(n)));}
    private GradientDrawable shape(int color,int radius,int outline){GradientDrawable d=new GradientDrawable();d.setColor(color);d.setCornerRadius(dp(radius));if(outline!=0)d.setStroke(dp(.7f),outline);return d;}
    private Drawable ripple(int color,int radius,int stroke){return new RippleDrawable(ColorStateList.valueOf(dark?0x20ffffff:0x1b76562d),shape(color,radius,stroke),shape(0xffffffff,radius,0));}
    private Drawable glyph(String id,int c,int size){int res=getResources().getIdentifier("glyph_"+id,"drawable",getPackageName());if(res==0)res=R.drawable.glyph_tune;Drawable d=getDrawable(res).mutate();d.setTint(c);d.setBounds(0,0,dp(size),dp(size));return d;}
    private ImageView iconView(String id,int c,int size){ImageView v=new ImageView(this);v.setImageDrawable(glyph(id,c,size));v.setScaleType(ImageView.ScaleType.FIT_CENTER);v.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO);return v;}
    private Button button(String label){Button b=new Button(this);b.setText(label);b.setAllCaps(false);b.setTextSize(14);b.setTypeface(b.getTypeface(),Typeface.NORMAL);b.setLetterSpacing(0);b.setMinHeight(dp(48));b.setMinimumHeight(dp(48));b.setMinWidth(0);b.setMinimumWidth(0);b.setPadding(dp(14),dp(9),dp(14),dp(9));b.setStateListAnimator(null);b.setGravity(Gravity.START|Gravity.CENTER_VERTICAL);style(b,BG,INK,OUTLINE);return b;}
    private void style(Button b,int bg,int fg,int outline){b.setBackground(ripple(bg,13,outline));b.setTextColor(new ColorStateList(new int[][]{new int[]{-android.R.attr.state_enabled},new int[]{}},new int[]{MUTED,fg}));}
    private void actionIcon(Button b,String id,int c){b.setCompoundDrawables(null,null,glyph(id,c,20),null);b.setCompoundDrawablePadding(dp(8));}
    private Button primary(String label,String id){Button b=button(label);style(b,TONAL,ACC,0);actionIcon(b,id,ACC);return b;}
    private Button secondary(String label,String id){Button b=button(label);style(b,BG,ACC,OUTLINE);actionIcon(b,id,ACC);return b;}
    private Button quiet(String label){Button b=button(label);style(b,BG,ACC,0);return b;}
    private void addFull(LinearLayout parent,View v){parent.addView(v,new LinearLayout.LayoutParams(-1,-2));}
    private void spacerRow(LinearLayout parent,View left,View right){LinearLayout r=row();parent.addView(r);r.addView(left,new LinearLayout.LayoutParams(0,-2,1));r.addView(right,new LinearLayout.LayoutParams(-2,-2));}
    private void divider(LinearLayout parent){View v=new View(this);v.setBackgroundColor(OUTLINE);LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(-1,dp(.55f));lp.setMargins(0,dp(7),0,dp(7));parent.addView(v,lp);}
    private void label(LinearLayout parent,String s){parent.addView(txt(s,12,MUTED));gap(parent,4);}
    private void section(LinearLayout parent,String s){parent.addView(txt(s,27,INK));gap(parent,12);}
    private LinearLayout surface(LinearLayout parent,int color,int outline){LinearLayout p=col();p.setPadding(dp(13),dp(12),dp(13),dp(12));p.setBackground(shape(color,16,outline));addFull(parent,p);return p;}
    private void clickable(View v,Runnable r){v.setFocusable(true);v.setClickable(true);v.setOnClickListener(x->r.run());}
    private void enabled(View v,boolean yes){if(v!=null){v.setEnabled(yes);v.setAlpha(yes?1f:.48f);}}
    @Override public void onCreate(Bundle saved){
        db=getSharedPreferences("dac_backup",0);palette();setTheme(dark?R.style.AppThemeDark:R.style.AppTheme);super.onCreate(saved);
        usb=(UsbManager)getSystemService(USB_SERVICE);getWindow().setStatusBarColor(BG);getWindow().setNavigationBarColor(CARD);
        getWindow().getDecorView().setSystemUiVisibility(dark?0:View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR|View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR);
        getWindow().setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE);
        LinearLayout screen=col();screen.setBackgroundColor(BG);screen.setFocusableInTouchMode(true);setContentView(screen);
        LinearLayout header=row();header.setPadding(dp(18),dp(2),dp(10),dp(2));header.setMinimumHeight(dp(54));addFull(screen,header);
        backButton=new ImageButton(this);backButton.setImageDrawable(glyph("back",INK,24));backButton.setBackground(ripple(BG,13,0));backButton.setContentDescription("Back to device");header.addView(backButton,new LinearLayout.LayoutParams(dp(44),dp(48)));backButton.setOnClickListener(v->selectTab(2));backButton.setVisibility(View.GONE);
        toolbarTitle=txt("Tonal",21,INK);header.addView(toolbarTitle,new LinearLayout.LayoutParams(0,-2,1));
        moreButton=new ImageButton(this);moreButton.setImageDrawable(glyph("more",INK,24));moreButton.setBackground(ripple(BG,13,0));moreButton.setContentDescription("Appearance and options");header.addView(moreButton,new LinearLayout.LayoutParams(dp(48),dp(48)));moreButton.setOnClickListener(v->menu());
        sc=new ScrollView(this);sc.setFillViewport(false);sc.setClipToPadding(false);sc.setVerticalScrollBarEnabled(false);screen.addView(sc,new LinearLayout.LayoutParams(-1,0,1));
        root=col();root.setPadding(dp(18),dp(4),dp(18),dp(10));sc.addView(root);
        tuneSection=col();profilesSection=col();deviceSection=col();diagnosticSection=col();for(LinearLayout x:new LinearLayout[]{tuneSection,profilesSection,deviceSection,diagnosticSection})addFull(root,x);
        makeTune();makeProfiles();makeDevice();makeDiagnostics();
        footer=col();footer.setPadding(dp(18),dp(4),dp(18),dp(8));footer.setBackgroundColor(BG);addFull(screen,footer);
        actionHint=txt("Preview not applied",11,MUTED);addFull(footer,actionHint);gap(footer,3);
        apply=primary("Apply to DAC","check");addFull(footer,apply);apply.setOnClickListener(v->{
            try{byte[] target=Protocol.raw(draft);Protocol.checkNewRaw(target);confirm("Write hardware EQ","Apply this preview directly to the connected DAC and verify readback? Pause playback and remove the IEMs. No flash, firmware, EQ switch or DAC-gain changes. Unplug persistence is unverified.",()->start("apply",target));}
            catch(Exception e){show(e.getMessage(),false);}
        });
        profileFooter=row();addFull(footer,profileFooter);
        profileImport=primary("Import profile","down");profileFooter.addView(profileImport,new LinearLayout.LayoutParams(0,-2,1.55f));
        profileExport=secondary("Export","upload");LinearLayout.LayoutParams exp=new LinearLayout.LayoutParams(0,-2,1);exp.setMargins(dp(9),0,0,0);profileFooter.addView(profileExport,exp);
        profileImport.setOnClickListener(v->importProfile());profileExport.setOnClickListener(v->exportDraft());
        read=primary("Read DAC","scan");addFull(footer,read);read.setOnClickListener(v->readDevice());
        nav=row();nav.setBackgroundColor(CARD);nav.setPadding(dp(8),dp(7),dp(8),dp(6));addFull(screen,nav);
        String[] tabNames={"Tune","Profiles","Device"},ids={"tune","bookmark","device"};
        for(int i=0;i<3;i++){
            final int j=i;LinearLayout item=col();item.setGravity(Gravity.CENTER);navItems[i]=item;item.setPadding(dp(3),dp(2),dp(3),dp(2));nav.addView(item,new LinearLayout.LayoutParams(0,-2,1));
            FrameLayout holder=new FrameLayout(this);LinearLayout.LayoutParams hp=new LinearLayout.LayoutParams(dp(39),dp(35));item.addView(holder,hp);ImageView g=iconView(ids[i],MUTED,24);navGlyphs[i]=g;FrameLayout.LayoutParams gi=new FrameLayout.LayoutParams(dp(24),dp(24),Gravity.CENTER);holder.addView(g,gi);
            TextView lbl=txt(tabNames[i],11,MUTED);lbl.setGravity(Gravity.CENTER);navLabels[i]=lbl;item.addView(lbl);item.setContentDescription(tabNames[i]);clickable(item,()->selectTab(j));
        }
        IntentFilter f=new IntentFilter(USB_ACCESS);f.addAction(UsbManager.ACTION_USB_DEVICE_ATTACHED);f.addAction(UsbManager.ACTION_USB_DEVICE_DETACHED);if(Build.VERSION.SDK_INT>=33)registerReceiver(rx,f,Context.RECEIVER_NOT_EXPORTED);else registerReceiver(rx,f);receiver=true;viewReady=true;
        if(saved!=null&&saved.getByteArray("draft")!=null){selectedBand=Math.max(0,Math.min(4,saved.getInt("band",0)));category=Math.max(0,Math.min(2,saved.getInt("category",0)));try{setDraft(saved.getByteArray("draft"),saved.getString("name","Custom"),saved.getInt("preset",-1));}catch(Exception e){setPreset(0);}}
        else setPreset(0);
        selectTab(saved==null?0:Math.max(0,Math.min(2,saved.getInt("tab",0))));buttons();
    }
    private void makeTune(){
        LinearLayout dev=row();dev.setPadding(0,dp(4),0,dp(4));dev.setMinimumHeight(dp(58));addFull(tuneSection,dev);ImageView product=iconView("device",ACC,34);product.setBackground(shape(CARD,14,0));product.setPadding(dp(10),dp(10),dp(10),dp(10));dev.addView(product,new LinearLayout.LayoutParams(dp(53),dp(53)));
        LinearLayout devName=col();LinearLayout.LayoutParams dn=new LinearLayout.LayoutParams(0,-2,1);dn.setMargins(dp(12),0,0,0);dev.addView(devName,dn);devName.addView(txt("EW300 DSP",17,INK));tuneConnection=txt("Disconnected",12,MUTED);devName.addView(tuneConnection);dev.addView(iconView("chevron",MUTED,18),new LinearLayout.LayoutParams(dp(24),dp(24)));clickable(dev,()->{selectTab(2);if(latest==null&&!busy)readDevice();});
        gap(tuneSection,15);
        LinearLayout head=row();addFull(tuneSection,head);head.addView(txt("Equalizer",27,INK),new LinearLayout.LayoutParams(0,-2,1));choosePreset=secondary("Flat","caret");choosePreset.setMinHeight(dp(44));choosePreset.setTextSize(13);choosePreset.setSingleLine(true);choosePreset.setEllipsize(TextUtils.TruncateAt.END);head.addView(choosePreset,new LinearLayout.LayoutParams(dp(140),-2));choosePreset.setOnClickListener(v->{category=selectedPreset>=10?1:selectedPreset>=0?0:2;selectTab(1);});
        gap(tuneSection,6);
        LinearLayout legend=row();addFull(tuneSection,legend);legend.addView(txt("─ Preview   ┄ DAC readback",12,MUTED),new LinearLayout.LayoutParams(0,-2,1));
        scaleButton=quiet("Auto scale");scaleButton.setTextSize(11);scaleButton.setMinHeight(dp(36));scaleButton.setPadding(dp(6),0,0,0);legend.addView(scaleButton,new LinearLayout.LayoutParams(-2,-2));scaleButton.setOnClickListener(v->{wideScale=!wideScale;scaleButton.setText(wideScale?"Wide scale":"Auto scale");plot.invalidate();});
        plot=new Plot();int h=getResources().getConfiguration().screenHeightDp;int graphHeight=Math.max(192,Math.min(283,(int)(h*.31)));tuneSection.addView(plot,new LinearLayout.LayoutParams(-1,dp(graphHeight)));
        TextView tips=txt("Drag to tune · tap a point to select",11,MUTED);addFull(tuneSection,tips);gap(tuneSection,9);
        LinearLayout bandRow=row();addFull(tuneSection,bandRow);bandRow.addView(txt("Selected band",12,MUTED),new LinearLayout.LayoutParams(0,-2,1));
        for(int i=0;i<5;i++){final int j=i;Button b=button(""+(i+1));b.setGravity(Gravity.CENTER);b.setPadding(0,0,0,0);b.setMinHeight(dp(44));b.setTextSize(13);bandButtons[i]=b;LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(dp(38),dp(44));lp.setMargins(dp(1),0,dp(1),0);bandRow.addView(b,lp);b.setContentDescription("Select band "+(i+1));b.setOnClickListener(v->{selectedBand=j;updateVisual();});}
        gap(tuneSection,5);
        LinearLayout vals=row();vals.setPadding(dp(5),dp(7),dp(5),dp(7));vals.setBackground(shape(BG,15,OUTLINE));addFull(tuneSection,vals);
        String[] l={"Frequency","Gain","Q"};for(int i=0;i<3;i++){LinearLayout c=col();c.setGravity(Gravity.CENTER);c.setPadding(dp(3),dp(2),dp(3),dp(2));vals.addView(c,new LinearLayout.LayoutParams(0,-2,1));c.addView(txt(l[i],11,MUTED));bandValues[i]=txt("—",18,INK);c.addView(bandValues[i]);clickable(c,()->openBandEditor());if(i<2){View sep=new View(this);sep.setBackgroundColor(OUTLINE);vals.addView(sep,new LinearLayout.LayoutParams(dp(.7f),dp(42)));}}
        LinearLayout control=row();addFull(tuneSection,control);editBand=quiet("Edit band");actionIcon(editBand,"chevron",ACC);control.addView(editBand,new LinearLayout.LayoutParams(0,-2,1));editBand.setOnClickListener(v->openBandEditor());compareOriginal=quiet("Compare original");compareOriginal.setTextColor(MUTED);compareOriginal.setGravity(Gravity.END|Gravity.CENTER_VERTICAL);control.addView(compareOriginal,new LinearLayout.LayoutParams(-2,-2));compareOriginal.setOnClickListener(v->{showOriginal=!showOriginal;updateVisual();buttons();});
        previewNotice=txt("Preview not applied",12,MUTED);addFull(tuneSection,previewNotice);
    }
    private void makeProfiles(){
        section(profilesSection,"Sound profiles");
        LinearLayout cats=row();addFull(profilesSection,cats);String[] names={"Built-in","Fun","My profiles"};
        for(int i=0;i<3;i++){final int j=i;Button b=quiet(names[i]);b.setGravity(Gravity.CENTER);b.setTextSize(13);b.setPadding(0,dp(6),0,dp(6));catButtons[i]=b;cats.addView(b,new LinearLayout.LayoutParams(0,-2,1));b.setOnClickListener(v->{category=j;search.setText("");refreshProfileList();});}
        gap(profilesSection,6);
        search=new EditText(this);search.setSingleLine(true);search.setTextSize(14);search.setHint("Search your profiles");search.setTextColor(INK);search.setHintTextColor(MUTED);search.setPadding(dp(12),dp(10),dp(12),dp(10));search.setBackground(shape(CARD,12,0));search.setCompoundDrawables(glyph("search",MUTED,20),null,null,null);search.setCompoundDrawablePadding(dp(8));search.setInputType(InputType.TYPE_CLASS_TEXT);search.setImeOptions(android.view.inputmethod.EditorInfo.IME_ACTION_SEARCH);search.setMinimumHeight(dp(48));addFull(profilesSection,search);
        search.addTextChangedListener(new TextWatcher(){public void beforeTextChanged(CharSequence s,int start,int c,int a){}public void onTextChanged(CharSequence s,int st,int b,int c){filter=s.toString();if(viewReady)refreshProfileList();}public void afterTextChanged(Editable e){}});
        gap(profilesSection,12);LinearLayout count=row();addFull(profilesSection,count);searchLabel=txt("Sound profiles",12,ACC);count.addView(searchLabel,new LinearLayout.LayoutParams(0,-2,1));libraryCount=txt("",12,MUTED);count.addView(libraryCount);gap(profilesSection,6);
        profileList=col();addFull(profilesSection,profileList);gap(profilesSection,10);
        profileSave=secondary("Save current tuning","plus");addFull(profilesSection,profileSave);profileSave.setOnClickListener(v->saveNamed());
    }
    private void makeDevice(){
        ImageView art=new ImageView(this);art.setImageResource(R.drawable.device_art);art.setScaleType(ImageView.ScaleType.FIT_CENTER);art.setPadding(dp(8),dp(5),dp(8),dp(5));art.setBackground(shape(CARD,20,0));art.setContentDescription("Generated EW300 DSP IEM artwork");deviceSection.addView(art,new LinearLayout.LayoutParams(-1,dp(185)));gap(deviceSection,10);
        LinearLayout d=row();addFull(deviceSection,d);d.addView(txt("EW300 DSP",29,INK),new LinearLayout.LayoutParams(0,-2,1));deviceConnection=txt("Disconnected",12,MUTED);deviceConnection.setPadding(dp(10),dp(6),dp(10),dp(6));d.addView(deviceConnection);deviceSection.addView(txt("USB-C in-ear monitor",13,MUTED));gap(deviceSection,17);
        LinearLayout metricRow=row();addFull(deviceSection,metricRow);String[] names={"Hardware EQ","Firmware","DAC gain"};
        for(int i=0;i<3;i++){LinearLayout m=col();m.setGravity(Gravity.CENTER);metricRow.addView(m,new LinearLayout.LayoutParams(0,-2,1));metrics[i]=txt("—",21,INK);m.addView(metrics[i]);m.addView(txt(names[i],11,MUTED));if(i<2){View v=new View(this);v.setBackgroundColor(OUTLINE);metricRow.addView(v,new LinearLayout.LayoutParams(dp(.7f),dp(45)));}}
        gap(deviceSection,10);divider(deviceSection);gap(deviceSection,5);
        LinearLayout ready=surface(deviceSection,BG,GOOD);LinearLayout rr=row();addFull(ready,rr);rr.addView(iconView("shield",GOOD,24),new LinearLayout.LayoutParams(dp(28),dp(30)));LinearLayout labels=col();LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(0,-2,1);lp.setMargins(dp(10),0,dp(5),0);rr.addView(labels,lp);state=txt("Connect your device",16,INK);stateDetail=txt("Read DAC to get its settings.",12,MUTED);labels.addView(state);labels.addView(stateDetail);rr.addView(iconView("chevron",MUTED,18),new LinearLayout.LayoutParams(dp(20),dp(20)));clickable(ready,()->{if(db.contains("pending"))openBackup();else showDiagnostics();});
        gap(deviceSection,15);label(deviceSection,"Device settings");
        settingRow(deviceSection,"pulse","Hardware diagnostics","Test result, safe range and details",()->showDiagnostics());
        divider(deviceSection);
        settingRow(deviceSection,"restore","Backup & restore","Original tuning and recovery",()->openBackup());
    }
    private void makeDiagnostics(){
        section(diagnosticSection,"Hardware status");
        LinearLayout d=surface(diagnosticSection,BG,GOOD);diagState=txt("Hardware not read",17,GOOD);diagStatus=txt("Read the connected DAC first.",12,MUTED);d.addView(diagState);d.addView(diagStatus);gap(diagnosticSection,15);
        label(diagnosticSection,"Live readback");String[] names={"USB device","Firmware","EQ","DAC gain (read-only)"};
        for(int i=0;i<names.length;i++){LinearLayout r=row();r.setMinimumHeight(dp(40));addFull(diagnosticSection,r);r.addView(txt(names[i],13,MUTED),new LinearLayout.LayoutParams(0,-2,1));diagValues[i]=txt("—",13,INK);diagValues[i].setGravity(Gravity.END);r.addView(diagValues[i]);divider(diagnosticSection);}
        gap(diagnosticSection,3);label(diagnosticSection,"Conservative app limits");LinearLayout limits=surface(diagnosticSection,CARD,0);limits.addView(txt("Frequency    20–12,000 stored Hz",13,INK));gap(limits,5);limits.addView(txt("Per-band gain    −12 to +3 dB",13,INK));gap(limits,5);limits.addView(txt("Q    0.2–5  ·  Total boost ≤ +3 dB",13,INK));gap(diagnosticSection,7);diagnosticSection.addView(txt("Physical hardware maximum and unplug persistence are not verified.",12,MUTED));gap(diagnosticSection,12);
        test=secondary("Test & restore one band","restore");addFull(diagnosticSection,test);test.setOnClickListener(v->confirm("Test hardware","Temporarily change only band 1, read it back, and restore the exact previous bytes. Pause playback and remove the IEMs.",()->start("test",null)));gap(diagnosticSection,7);
        LinearLayout rangeCard=surface(diagnosticSection,CARD,0);rangeCard.addView(txt("Safe range test",16,INK));rangeResult=txt("Not run yet. Restores previous settings after every verified probe.",12,MUTED);rangeCard.addView(rangeResult);gap(rangeCard,5);rangeCard.addView(txt("Pause playback and remove IEMs first. Does not discover the physical maximum.",11,MUTED));gap(diagnosticSection,8);
        range=primary("Run safe range test","shield");addFull(diagnosticSection,range);range.setOnClickListener(v->confirm("Safe range test","Probe up to six bounded single-band settings within the app limits, verifying and restoring the previous bytes after each successful probe. Stop if readback differs. Pause playback, remove the IEMs, and keep the cable connected. No volume, flash or firmware commands.",()->start("range",null)));gap(diagnosticSection,8);
        Button copy=secondary("Copy diagnostics","down");addFull(diagnosticSection,copy);copy.setOnClickListener(v->{copy("EW300 diagnostics",diagnosticText());Toast.makeText(this,"Diagnostics copied",Toast.LENGTH_SHORT).show();});
    }
    private void settingRow(LinearLayout parent,String glyph,String title,String desc,Runnable r){
        LinearLayout x=row();x.setMinimumHeight(dp(56));x.setPadding(dp(5),dp(5),dp(5),dp(5));x.setBackground(ripple(BG,12,0));addFull(parent,x);
        x.addView(iconView(glyph,ACC,24),new LinearLayout.LayoutParams(dp(27),dp(27)));LinearLayout c=col();LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(0,-2,1);lp.setMargins(dp(13),0,dp(7),0);x.addView(c,lp);c.addView(txt(title,15,INK));c.addView(txt(desc,12,MUTED));x.addView(iconView("chevron",MUTED,18),new LinearLayout.LayoutParams(dp(20),dp(20)));clickable(x,r);
    }
    private void showDiagnostics(){selectedTab=2;diagnostics=true;tuneSection.setVisibility(View.GONE);profilesSection.setVisibility(View.GONE);deviceSection.setVisibility(View.GONE);diagnosticSection.setVisibility(View.VISIBLE);toolbarTitle.setText("Diagnostics");backButton.setVisibility(View.VISIBLE);moreButton.setVisibility(View.GONE);footer.setVisibility(View.GONE);nav.setVisibility(View.GONE);sc.post(()->sc.scrollTo(0,0));buttons();}
    private void selectTab(int which){
        selectedTab=which;diagnostics=false;if(which!=1&&search!=null){search.clearFocus();((android.view.inputmethod.InputMethodManager)getSystemService(INPUT_METHOD_SERVICE)).hideSoftInputFromWindow(search.getWindowToken(),0);}toolbarTitle.setText("Tonal");backButton.setVisibility(View.GONE);moreButton.setVisibility(View.VISIBLE);nav.setVisibility(View.VISIBLE);footer.setVisibility(View.VISIBLE);
        tuneSection.setVisibility(which==0?View.VISIBLE:View.GONE);profilesSection.setVisibility(which==1?View.VISIBLE:View.GONE);deviceSection.setVisibility(which==2?View.VISIBLE:View.GONE);diagnosticSection.setVisibility(View.GONE);
        actionHint.setVisibility(which==1?View.GONE:View.VISIBLE);apply.setVisibility(which==0?View.VISIBLE:View.GONE);profileFooter.setVisibility(which==1?View.VISIBLE:View.GONE);read.setVisibility(which==2?View.VISIBLE:View.GONE);
        String[] ids={"tune","bookmark","device"};for(int i=0;i<3;i++){boolean on=i==which;FrameLayout frame=(FrameLayout)navGlyphs[i].getParent();frame.setBackground(on?shape(TONAL,12,0):null);navGlyphs[i].setImageDrawable(glyph(ids[i],on?ACC:MUTED,24));navLabels[i].setTextColor(on?INK:MUTED);navItems[i].setSelected(on);}
        if(which==1)refreshProfileList();sc.post(()->sc.scrollTo(0,0));buttons();
    }
    @Override public void onBackPressed(){if(diagnostics){selectTab(2);return;}if(selectedTab!=0){selectTab(0);return;}super.onBackPressed();}
    private void menu(){
        if(busy){Toast.makeText(this,"Wait for the DAC operation",Toast.LENGTH_SHORT).show();return;}
        String[] list={"Appearance","Accent colors","Use current DAC tuning","About Tonal"};
        new AlertDialog.Builder(this).setTitle("Tonal").setItems(list,(d,i)->{
            if(i==0)appearance();else if(i==1)accent();else if(i==2){if(latest==null)show("Read DAC first",false);else{setDraft(latest.raw,"Current DAC",-1);selectTab(0);}}else new AlertDialog.Builder(this).setTitle("Tonal v0.5").setMessage("Independent local-only hardware PEQ companion. Actual product-inspired generated artwork and original vector symbols. No Android audio effects, volume, firmware, flash or global EQ writes. Based on the documented Contour EW300 device report.").setPositiveButton("OK",null).show();
        }).show();
    }
    private void appearance(){String[] vals={"system","light","dark"},labels={"System default","Light","Dark"};int i=Arrays.asList(vals).indexOf(db.getString("ui.theme","system"));new AlertDialog.Builder(this).setTitle("Appearance").setSingleChoiceItems(labels,i,(d,w)->{d.dismiss();if(!vals[w].equals(db.getString("ui.theme","system"))){db.edit().putString("ui.theme",vals[w]).apply();recreate();}}).setNegativeButton("Cancel",null).show();}
    private void accent(){if(Build.VERSION.SDK_INT<31){show("Wallpaper accents require Android 12 or later",false);return;}new AlertDialog.Builder(this).setTitle("Accent colors").setSingleChoiceItems(new String[]{"EW300 champagne","System wallpaper"},db.getBoolean("ui.wallpaper",false)?1:0,(d,w)->{d.dismiss();db.edit().putBoolean("ui.wallpaper",w==1).apply();recreate();}).setNegativeButton("Cancel",null).show();}
    private void refreshProfileList(){
        if(profileList==null)return;for(int i=0;i<3;i++){catButtons[i].setBackground(ripple(i==category?TONAL:BG,9,0));catButtons[i].setTextColor(i==category?ACC:MUTED);catButtons[i].setSelected(i==category);}
        profileList.removeAllViews();String query=filter.trim().toLowerCase(Locale.ROOT);int n=0;
        if(category==2){
            searchLabel.setText("Saved on this phone");
            try{Map<String,byte[]> items=getProfiles();for(Map.Entry<String,byte[]> e:items.entrySet()){
                if(!e.getKey().toLowerCase(Locale.ROOT).contains(query))continue;
                final String name=e.getKey();final byte[] raw=e.getValue().clone();boolean selected=selectedPreset<0&&draftName.equalsIgnoreCase(name)&&Arrays.equals(Protocol.raw(draft),raw);
                makeProfileRow(name,selected?(isReadback()?"Saved · DAC readback":"Saved · Preview"):"Saved profile",profileIcon(name),Protocol.bands(raw),selected,()->{setDraft(raw,name,-1);selectTab(0);},()->manageProfile(name));n++;
            }}catch(Exception e){profileList.addView(txt("Unable to read library. Existing saved data preserved.",13,AMBER));}
        }else{
            searchLabel.setText(category==0?"Built-in signatures":"Fun signatures · EQ only");
            int start=category==0?0:10,end=category==0?10:Presets.NAMES.length;
            for(int i=start;i<end;i++){if(!Presets.NAMES[i].toLowerCase(Locale.ROOT).contains(query))continue;final int k=i;boolean selected=selectedPreset==i;makeProfileRow(Presets.NAMES[i],selected?(isReadback()?"DAC readback":"Preview"):descriptions[i],presetIcons[i],Presets.bands(i),selected,()->{setPreset(k);selectTab(0);},null);n++;}
        }
        libraryCount.setText(n+" profile"+(n==1?"":"s"));if(n==0)profileList.addView(txt(query.isEmpty()?"No saved profiles yet. Import or save your first tuning.":"No profiles match your search.",13,MUTED));
    }
    private String profileIcon(String name){for(int i=0;i<Presets.NAMES.length;i++)if(name.equalsIgnoreCase(Presets.NAMES[i]))return presetIcons[i];return "tune";}
    private void makeProfileRow(String name,String desc,String id,Protocol.Band[] bands,boolean selected,Runnable choose,Runnable menu){
        LinearLayout rr=row();rr.setMinimumHeight(dp(67));rr.setPadding(dp(8),dp(6),dp(4),dp(6));rr.setBackground(ripple(selected?TONAL:BG,13,0));addFull(profileList,rr);
        ImageView image=iconView(id,ACC,26);image.setPadding(dp(8),dp(8),dp(8),dp(8));image.setBackground(shape(CARD,13,0));rr.addView(image,new LinearLayout.LayoutParams(dp(42),dp(42)));
        LinearLayout c=col();LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(0,-2,1);lp.setMargins(dp(10),0,dp(6),0);rr.addView(c,lp);TextView title=txt(name,15,INK);title.setMaxLines(2);title.setEllipsize(TextUtils.TruncateAt.END);c.addView(title);TextView sub=txt(desc,11,MUTED);sub.setMaxLines(2);c.addView(sub);rr.addView(new Spark(bands),new LinearLayout.LayoutParams(dp(55),dp(32)));
        if(menu!=null){ImageButton more=new ImageButton(this);more.setImageDrawable(glyph("more",MUTED,20));more.setContentDescription("Manage "+name);more.setBackground(ripple(BG,9,0));rr.addView(more,new LinearLayout.LayoutParams(dp(42),dp(48)));more.setOnClickListener(v->{if(!busy)menu.run();});}
        else{rr.addView(iconView(selected?"check":"chevron",ACC,18),new LinearLayout.LayoutParams(dp(26),dp(26)));}
        clickable(rr,()->{if(!busy)choose.run();});rr.setContentDescription("Preview "+name);if(!selected)divider(profileList);
    }
    private void manageProfile(String name){
        try{Map<String,byte[]> p=getProfiles();byte[] raw=p.get(name);if(raw==null)return;
            new AlertDialog.Builder(this).setTitle(name).setItems(new String[]{"Rename","Copy shareable profile","Delete local profile"},(d,w)->{
                if(w==0)renameProfile(name,raw);else if(w==1){copy("EW300 profile",ProfileStore.exportProfile(name,raw));Toast.makeText(this,"Profile copied",Toast.LENGTH_SHORT).show();}
                else confirm("Delete local profile?","Delete "+name+" from your phone? DAC and original backup are not affected.",()->{try{Map<String,byte[]> m=getProfiles();m.remove(name);if(!db.edit().putString("profiles.v1",ProfileStore.encode(m)).remove("preset").commit())throw new Exception("Could not delete");refreshProfileList();buttons();}catch(Exception ex){show(ex.getMessage(),false);}});
            }).show();
        }catch(Exception e){show(e.getMessage(),false);}
    }
    private void renameProfile(String old,byte[] raw){EditText e=new EditText(this);e.setSingleLine(true);e.setText(old);e.setSelectAllOnFocus(true);new AlertDialog.Builder(this).setTitle("Rename profile").setView(e).setNegativeButton("Cancel",null).setPositiveButton("Save",(d,w)->{
        try{String n=ProfileStore.name(e.getText().toString());Map<String,byte[]> m=getProfiles();if(!old.equalsIgnoreCase(n)&&m.containsKey(n))throw new IllegalArgumentException("Profile name already exists");m.remove(old);m.put(n,raw);if(!db.edit().putString("profiles.v1",ProfileStore.encode(m)).remove("preset").commit())throw new IllegalArgumentException("Could not rename");if(draftName.equalsIgnoreCase(old)&&Arrays.equals(Protocol.raw(draft),raw))draftName=n;updateVisual();refreshProfileList();}catch(Exception ex){show(ex.getMessage(),false);}
    }).show();}
    private void saveNamed(){if(busy)return;try{byte[] raw=Protocol.raw(draft);ProfileStore.check(raw);EditText e=new EditText(this);e.setSingleLine(true);e.setHint("Profile name");e.setText(draftName.equals("Custom")?"":draftName);e.setSelectAllOnFocus(true);new AlertDialog.Builder(this).setTitle("Save phone profile").setMessage("Save the current preview to your phone. The DAC is not changed.").setView(e).setNegativeButton("Cancel",null).setPositiveButton("Save",(d,w)->commitProfile(e.getText().toString(),raw,false,false)).show();}catch(Exception e){show(e.getMessage(),false);}}
    private Map<String,byte[]> getProfiles(){Map<String,byte[]> p=ProfileStore.decode(db.getString("profiles.v1",""));if(p.isEmpty()&&db.contains("preset")){try{byte[] old=Protocol.hex(db.getString("preset",""));ProfileStore.check(old);p.put("My preset",old);}catch(Exception ignored){}}return p;}
    private void commitProfile(String name,byte[] raw,boolean overwrite,boolean imported){try{
        String n=ProfileStore.name(name);ProfileStore.check(raw);Map<String,byte[]> p=getProfiles();
        if(p.containsKey(n)&&!overwrite){confirm("Replace saved profile?","Replace "+n+" in the local library? No DAC changes.",()->commitProfile(n,raw,true,imported));return;}
        p.put(n,raw.clone());if(!db.edit().putString("profiles.v1",ProfileStore.encode(p)).remove("preset").commit())throw new IllegalArgumentException("Cannot save local profile");
        Toast.makeText(this,"Saved "+n+" on phone",Toast.LENGTH_SHORT).show();setDraft(raw,n,-1);category=2;filter="";search.setText("");if(imported)selectTab(0);else{selectTab(1);refreshProfileList();}buttons();
        }catch(Exception e){show(e.getMessage(),false);}}
    private void importProfile(){
        if(busy)return;EditText input=new EditText(this);input.setInputType(InputType.TYPE_CLASS_TEXT|InputType.TYPE_TEXT_FLAG_MULTI_LINE);input.setMinLines(4);input.setHint("Paste EW300-STUDIO profile");
        android.content.ClipboardManager cb=(android.content.ClipboardManager)getSystemService(CLIPBOARD_SERVICE);try{if(cb.hasPrimaryClip()){CharSequence c=cb.getPrimaryClip().getItemAt(0).coerceToText(this);if(c!=null&&c.toString().trim().startsWith("EW300-STUDIO\n")&&c.length()<12000)input.setText(c.toString());}}catch(Exception ignored){}
        new AlertDialog.Builder(this).setTitle("Import Studio profile").setMessage("Paste a profile export. The imported profile is saved locally and loaded as a preview. Nothing is written until Apply.").setView(input).setNegativeButton("Cancel",null).setPositiveButton("Import",(d,w)->{try{Map.Entry<String,byte[]> e=ProfileStore.importProfile(input.getText().toString());commitProfile(e.getKey(),e.getValue(),false,true);}catch(Exception e){show(e.getMessage(),false);}}).show();
    }
    private void exportDraft(){try{if(!validTarget())throw new IllegalArgumentException("Fix invalid preview before exporting");copy("Studio profile",ProfileStore.exportProfile(draftName,Protocol.raw(draft)));Toast.makeText(this,"Current profile copied",Toast.LENGTH_SHORT).show();}catch(Exception e){show(e.getMessage(),false);}}
    private void openBackup(){
        if(busy){Toast.makeText(this,"Wait for current DAC operation",Toast.LENGTH_SHORT).show();return;}
        String[] options={"Preview original tuning","Copy original backup","Restore original tuning","Recover interrupted write"};
        new AlertDialog.Builder(this).setTitle(db.contains("pending")?"Recovery required · Backup & restore":"Backup & restore").setItems(options,(d,w)->{
            try{if(w==0){setDraft(loadBackup("original",key),"Original",-1);selectTab(0);}else if(w==1){copy("EW300 original tuning","EW300 original raw backup (same cable only):\n"+Protocol.hex(loadBackup("original",key)));Toast.makeText(this,"Original backup copied",Toast.LENGTH_SHORT).show();}
            else if(w==2){if(!ready()||db.contains("pending")||!db.contains("original"))throw new IllegalArgumentException("Read DAC first; no recovery may be pending");confirm("Restore original","Write exact saved original bands to this same cable and verify readback. Pause playback and remove IEMs.",()->start("restore",null));}
            else {if(!ready()||!db.contains("pending"))throw new IllegalArgumentException("No matching pending backup or readback unavailable");confirm("Recover interrupted write","Restore exact pending pre-write bytes. Pause playback and remove IEMs.",()->start("undo",null));}}
            catch(Exception e){show(e.getMessage(),false);}
        }).setNegativeButton("Close",null).show();
    }
    private void openBandEditor(){
        if(busy||bandDialog!=null)return;bandDialog=new Dialog(this);LinearLayout sheet=col();sheet.setPadding(dp(18),dp(9),dp(18),dp(12));sheet.setBackground(shape(CARD,23,OUTLINE));
        View handle=new View(this);handle.setBackground(shape(MUTED,3,0));LinearLayout.LayoutParams handleParams=new LinearLayout.LayoutParams(dp(46),dp(3));handleParams.gravity=Gravity.CENTER;sheet.addView(handle,handleParams);gap(sheet,12);
        LinearLayout r=row();addFull(sheet,r);sheetTitle=txt("Band "+(selectedBand+1),23,INK);r.addView(sheetTitle,new LinearLayout.LayoutParams(0,-2,1));r.addView(txt("Peak filter",12,MUTED));gap(sheet,9);
        sheetSliders=new SeekBar[3];sheetValues=new TextView[3];String[] labels={"Frequency","Gain","Bandwidth (Q)"};
        for(int i=0;i<3;i++){final int kind=i;LinearLayout lab=row();addFull(sheet,lab);lab.addView(txt(labels[i],13,MUTED),new LinearLayout.LayoutParams(0,-2,1));sheetValues[i]=txt("—",15,INK);sheetValues[i].setPadding(dp(8),dp(6),0,dp(6));lab.addView(sheetValues[i]);clickable(sheetValues[i],()->exactValue(kind));
            LinearLayout sr=row();addFull(sheet,sr);Button minus=secondary("−","minus"),plus=secondary("+","plus");for(Button b:new Button[]{minus,plus}){b.setGravity(Gravity.CENTER);b.setCompoundDrawables(null,null,null,null);b.setPadding(0,0,0,0);b.setMinHeight(dp(48));b.setTextSize(20);}
            sr.addView(minus,new LinearLayout.LayoutParams(dp(48),dp(48)));SeekBar seek=new SeekBar(this);seek.setMax(kind==0?6400:kind==1?150:96);seek.setProgressTintList(ColorStateList.valueOf(ACC));seek.setThumbTintList(ColorStateList.valueOf(ACC));seek.setProgressBackgroundTintList(ColorStateList.valueOf(OUTLINE));seek.setPadding(dp(12),0,dp(12),0);seek.setContentDescription(labels[i]);sr.addView(seek,new LinearLayout.LayoutParams(0,dp(48),1));sr.addView(plus,new LinearLayout.LayoutParams(dp(48),dp(48)));sheetSliders[i]=seek;
            minus.setOnClickListener(v->step(kind,-1));plus.setOnClickListener(v->step(kind,1));
            seek.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){public void onProgressChanged(SeekBar b,int p,boolean user){if(!user||busy||filling)return;Protocol.Band z=draft[selectedBand];int f=kind==0?(int)Math.round(20*Math.exp(Math.log(600d)*p/6400d)):z.f;double g=kind==1?(p-120)/10d:z.g/10d;double q=kind==2?.2+p*.05:z.q/1000d;setOneBand(selectedBand,f,g,q);} public void onStartTrackingTouch(SeekBar b){}public void onStopTrackingTouch(SeekBar b){}});
            gap(sheet,8);
        }
        LinearLayout end=row();addFull(sheet,end);end.addView(txt("Changes stay in preview until Apply.",11,MUTED),new LinearLayout.LayoutParams(0,-2,1));Button done=primary("Done","check");done.setCompoundDrawables(null,null,null,null);done.setGravity(Gravity.CENTER);end.addView(done,new LinearLayout.LayoutParams(dp(90),-2));done.setOnClickListener(v->bandDialog.dismiss());
        ScrollView scroll=new ScrollView(this);scroll.addView(sheet);scroll.setFillViewport(false);bandDialog.setContentView(scroll);bandDialog.setOnDismissListener(d->{bandDialog=null;sheetSliders=null;sheetValues=null;sheetTitle=null;});
        Window w=bandDialog.getWindow();if(w!=null){w.setBackgroundDrawable(new ColorDrawable(Color.TRANSPARENT));w.setGravity(Gravity.BOTTOM);w.addFlags(WindowManager.LayoutParams.FLAG_DIM_BEHIND);WindowManager.LayoutParams a=w.getAttributes();a.dimAmount=.08f;w.setAttributes(a);}
        bandDialog.show();if(w!=null){w.setLayout(-1,-2);w.setGravity(Gravity.BOTTOM);}
        updateVisual();
    }
    private void step(int kind,int direction){Protocol.Band z=draft[selectedBand];int hz=z.f;double g=z.g/10d,q=z.q/1000d;if(kind==0)hz+=direction*Math.max(1,(int)Math.round(hz*.025));else if(kind==1)g+=direction*.1;else q+=direction*.05;setOneBand(selectedBand,hz,g,q);}
    private void exactValue(int kind){Protocol.Band z=draft[selectedBand];EditText e=new EditText(this);e.setSingleLine(true);e.setInputType(InputType.TYPE_CLASS_NUMBER|(kind==0?0:InputType.TYPE_NUMBER_FLAG_DECIMAL)|(kind==1?InputType.TYPE_NUMBER_FLAG_SIGNED:0));e.setText(kind==0?Integer.toString(z.f):kind==1?String.format(Locale.US,"%.1f",z.g/10d):String.format(Locale.US,"%.3f",z.q/1000d));e.setSelectAllOnFocus(true);new AlertDialog.Builder(this).setTitle(new String[]{"Stored frequency (Hz)","Gain (dB)","Bandwidth (Q)"}[kind]).setView(e).setNegativeButton("Cancel",null).setPositiveButton("Set",(d,w)->{try{String v=e.getText().toString().trim();Protocol.Band b=Protocol.edit(kind==0?Integer.parseInt(v):z.f,kind==1?Double.parseDouble(v):z.g/10d,kind==2?Double.parseDouble(v):z.q/1000d);Protocol.Band[] next=draft.clone();next[selectedBand]=b;Protocol.checkNew(next);setDraft(Protocol.raw(next),"Custom",-1);}catch(Exception ex){show(ex.getMessage(),false);}}).show();}
    private void confirm(String title,String body,Runnable r){new AlertDialog.Builder(this).setTitle(title).setMessage(body).setNegativeButton("Cancel",null).setPositiveButton("Continue",(d,w)->r.run()).show();}
    private void copy(String label,String content){android.content.ClipboardManager cb=(android.content.ClipboardManager)getSystemService(CLIPBOARD_SERVICE);cb.setPrimaryClip(ClipData.newPlainText(label,content));}
    private void show(String s,boolean ok){lastStatus=s==null?"Operation failed":s;statusOk=ok;if(viewReady){buttons();if(!ok||selectedTab!=2)Toast.makeText(this,lastStatus,Toast.LENGTH_LONG).show();}}
    private boolean ready(){UsbDevice d=Hardware.find(usb);return d!=null&&latest!=null&&qualified&&latest.on()&&connectedDevice!=null&&connectedDevice.equals(d.getDeviceName());}
    private boolean validTarget(){try{Protocol.checkNewRaw(Protocol.raw(draft));return true;}catch(Exception ignored){return false;}}
    private boolean isReadback(){return latest!=null&&Arrays.equals(latest.raw,Protocol.raw(draft));}
    private void buttons(){
        if(!viewReady)return;
        UsbDevice d=Hardware.find(usb);boolean attached=d!=null,ready=ready(),pending=db.contains("pending");
        String conn=attached?"●  Connected":"Not connected";tuneConnection.setText(conn);tuneConnection.setTextColor(attached?GOOD:MUTED);deviceConnection.setText(attached?"Connected":"Disconnected");deviceConnection.setTextColor(attached?GOOD:MUTED);deviceConnection.setBackground(shape(attached?GOOD_BG:CARD,13,0));
        String[] values={"—","—","—"};
        if(latest!=null){values[0]=latest.on()?"5 bands":"Off";values[1]=latest.firmware();values[2]=latest.gain[0]==latest.gain[1]?String.format(Locale.US,"%+.0f dB",latest.gain[0]*.5):String.format(Locale.US,"%+.1f/%+.1f",latest.gain[0]*.5,latest.gain[1]*.5);}
        for(int i=0;i<3;i++)metrics[i].setText(values[i]);
        diagValues[0].setText(attached?"31B2:0111":"—");diagValues[1].setText(values[1]);diagValues[2].setText(latest==null?"—":latest.on()?"On · 5 peak bands":"Off");diagValues[3].setText(latest==null?"—":String.format(Locale.US,"%+.1f / %+.1f dB",latest.gain[0]*.5,latest.gain[1]*.5));
        String health=busy?"Working…":pending?"Recovery required":!attached?"Connect your IEM":latest==null?"Read hardware settings":!qualified?"Read-only state":tested?"Ready to tune":"Run reversible test";
        state.setText(health);state.setTextColor(pending?AMBER:ready&&tested?GOOD:INK);stateDetail.setText(busy?"USB operation in progress":pending?"Restore pending snapshot before tuning":!attached?"Plug in the EW300 DSP USB-C cable":!statusOk?lastStatus:ready&&tested?"Hardware test passed":lastStatus);
        diagState.setText(pending?"Recovery required":tested&&ready?"Reversible test passed":busy?"Working…":"Hardware test "+(latest==null?"not read":"not verified"));diagState.setTextColor(pending?AMBER:ready&&tested?GOOD:INK);diagStatus.setText(lastStatus);
        String rangeText="Not run yet · restores previous settings.";
        if(key!=null&&latest!=null&&key.equals(db.getString("range.key",""))&&Protocol.guardFingerprint(latest).equals(db.getString("range.guard","")))rangeText=db.getString("range.result",rangeText);
        rangeResult.setText(pending?"Recovery required before another hardware test.":rangeText);
        boolean canApply=ready&&tested&&!busy&&!pending&&validTarget()&&!isReadback();enabled(apply,canApply);style(apply,canApply?TONAL:CARD,canApply?ACC:MUTED,0);actionIcon(apply,"check",canApply?ACC:MUTED);
        apply.setText(busy?"Working…":isReadback()&&ready?"Verified DAC setting":"Apply to DAC");
        actionHint.setText(selectedTab==2?"Read the current hardware settings":busy?"USB operation in progress":pending?"Recovery pending · open Device":!attached?"Connect EW300 DSP":latest==null?"Open Device · Read DAC":!qualified?"Read-only firmware / state":!tested?"Open Device · run reversible test":!validTarget()?"Adjust preview within app limits":isReadback()?"Preview matches last DAC readback":"Ready to apply "+draftName+" to USB DAC");
        enabled(read,attached&&!busy);enabled(test,ready&&!busy&&!pending&&!tested);test.setText(tested&&ready?"Reversible test verified":"Test & restore one band");
        boolean rangeAllowed=false;try{if(ready&&tested&&!pending){Protocol.checkNewRaw(latest.raw);rangeAllowed=true;}}catch(Exception ignored){}
        enabled(range,rangeAllowed&&!busy);enabled(profileImport,!busy);enabled(profileExport,!busy&&validTarget());enabled(profileSave,!busy&&validTarget());enabled(choosePreset,!busy);enabled(editBand,!busy);enabled(compareOriginal,!busy&&originalOverlay!=null);
        for(Button b:bandButtons)enabled(b,!busy);
        if(sheetSliders!=null)for(SeekBar b:sheetSliders)if(b!=null)b.setEnabled(!busy);
    }
    private void setPreset(int i){if(!busy)setDraft(Protocol.raw(Presets.bands(i)),Presets.NAMES[i],i);}
    private void setDraft(byte[] raw,String name,int preset){draft=Protocol.bands(raw);draftName=name;selectedPreset=preset>=0&&preset<Presets.NAMES.length?preset:-1;updateVisual();buttons();}
    private void setOneBand(int i,int hz,double gain,double q){
        if(busy||!viewReady)return;int other=0;for(int n=0;n<5;n++)if(n!=i)other+=Math.max(0,draft[n].g);
        gain=Math.min(gain,(30-other)/10d);
        Protocol.Band z=Protocol.edit(Math.max(20,Math.min(12000,hz)),Math.max(-12,Math.min(3,gain)),Math.max(.2,Math.min(5,q)));
        draft[i]=z;draftName="Custom";selectedPreset=-1;updateVisual();buttons();
    }
    private void updateVisual(){
        if(!viewReady)return;
        choosePreset.setText(draftName);previewNotice.setText(!validTarget()?"Preview exceeds app limits":isReadback()?"Matches the last DAC readback":"Preview not applied");previewNotice.setTextColor(!validTarget()?AMBER:isReadback()?GOOD:MUTED);
        Protocol.Band z=draft[selectedBand];String[] v={z.f+" Hz",String.format(Locale.US,"%+.1f dB",z.g/10d),String.format(Locale.US,"%.2f",z.q/1000d)};
        for(int i=0;i<3;i++)bandValues[i].setText(v[i]);for(int i=0;i<5;i++){style(bandButtons[i],i==selectedBand?TONAL:BG,i==selectedBand?ACC:MUTED,0);bandButtons[i].setSelected(i==selectedBand);}
        compareOriginal.setText(showOriginal?"Hide original":"Compare original");if(showOriginal&&originalOverlay!=null)previewNotice.append(" · amber: original");
        if(sheetSliders!=null){sheetTitle.setText("Band "+(selectedBand+1));filling=true;for(int i=0;i<3;i++)sheetValues[i].setText(v[i]);sheetSliders[0].setProgress((int)Math.round(Math.log(Math.max(20,z.f)/20d)/Math.log(600)*6400));sheetSliders[1].setProgress(z.g+120);sheetSliders[2].setProgress((int)Math.round((z.q/1000d-.2)/.05));filling=false;}
        plot.invalidate();
    }
    private void render(Protocol.Snapshot s){setDraft(s.raw,"Current DAC",-1);}
    private String diagnosticText(){Protocol.Snapshot s=latest;String info=s==null?"No current readback":("Firmware "+s.firmware()+"\nEQ "+(s.on()?"on":"off")+"\nRaw bands "+Protocol.hex(s.raw)+"\nDigital gain "+s.gain[0]*.5+"/"+s.gain[1]*.5+" dB");
        return "Tonal v0.5 · EW300 DSP\n31B2:0111\n"+lastStatus+"\n"+info+"\nSafe range test: "+rangeResult.getText()+"\nConservative limits only; physical maximum unknown.";}
    @Override protected void onSaveInstanceState(Bundle out){super.onSaveInstanceState(out);out.putByteArray("draft",Protocol.raw(draft));out.putString("name",draftName);out.putInt("preset",selectedPreset);out.putInt("band",selectedBand);out.putInt("tab",selectedTab);out.putInt("category",category);}
    private static double gain(Protocol.Band z,double f){if(z.type!=0)return 0;
        double A=Math.pow(10,z.g/400d),w=2*Math.PI*f/48000,w0=2*Math.PI*Math.min(z.f,23000)/48000,alpha=Math.sin(w0)/(2*z.q/1000d),co=Math.cos(w0);
        double nr=1+alpha*A-2*co*Math.cos(w)+(1-alpha*A)*Math.cos(2*w),ni=2*co*Math.sin(w)-(1-alpha*A)*Math.sin(2*w);
        double dr=1+alpha/A-2*co*Math.cos(w)+(1-alpha/A)*Math.cos(2*w),di=2*co*Math.sin(w)-(1-alpha/A)*Math.sin(2*w);
        return 10*Math.log10(Math.max(1e-30,(nr*nr+ni*ni)/(dr*dr+di*di)));
    }
    private static double combined(Protocol.Band[] b,double f){double sum=0;for(Protocol.Band z:b)sum+=gain(z,f);return sum;}
    private final class Spark extends View{
        private final Protocol.Band[] b;private final Paint p=new Paint(Paint.ANTI_ALIAS_FLAG);
        Spark(Protocol.Band[] x){super(MainActivity.this);b=x.clone();setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO);}
        @Override protected void onDraw(Canvas c){float w=getWidth(),h=getHeight();if(w<2||h<2)return;Path a=new Path();
            for(int i=0;i<=60;i++){double f=20*Math.exp(Math.log(600d)*i/60d),g=combined(b,f);float x=w*i/60f,y=h*.45f-(float)Math.max(-9,Math.min(3,g))*h*.055f;if(i==0)a.moveTo(x,y);else a.lineTo(x,y);}p.setColor(ACC);p.setStrokeWidth(dp(1));p.setStyle(Paint.Style.STROKE);p.setStrokeCap(Paint.Cap.ROUND);c.drawPath(a,p);
        }
    }
    private final class Plot extends View{
        final Paint p=new Paint(Paint.ANTI_ALIAS_FLAG);final double LOG=Math.log(600d);float topDb=3,bottomDb=-6;boolean dragging=false;
        Plot(){super(MainActivity.this);setContentDescription("Interactive parametric EQ. Drag points for frequency and gain. Select a band and use Edit band for exact values.");setFocusable(true);}
        float left(){return dp(29);}float right(){return getWidth()-dp(10);}float top(){return dp(12);}float bottom(){return getHeight()-dp(28);}
        float fx(double f){return left()+(right()-left())*(float)(Math.log(Math.max(20,Math.min(12000,f))/20d)/LOG);}
        float gy(double g){return top()+(bottom()-top())*(float)((topDb-Math.max(bottomDb,Math.min(topDb,g)))/(topDb-bottomDb));}
        double fromX(float x){return 20*Math.exp(LOG*Math.max(0,Math.min(1,(x-left())/(right()-left()))));}
        double fromY(float y){return topDb-Math.max(0,Math.min(1,(y-top())/(bottom()-top())))*(topDb-bottomDb);}
        void autoRange(Protocol.Band[] actual,Protocol.Band[] original){if(dragging)return;double lo=-6,hi=3;ArrayList<Protocol.Band[]> curves=new ArrayList<>();curves.add(draft);if(actual!=null)curves.add(actual);if(original!=null)curves.add(original);
            for(Protocol.Band[] b:curves){for(Protocol.Band z:b){lo=Math.min(lo,z.g/10d);hi=Math.max(hi,z.g/10d);}for(int i=0;i<=120;i++){double g=combined(b,20*Math.exp(LOG*i/120d));lo=Math.min(lo,g);hi=Math.max(hi,g);}}
            bottomDb=(float)(Math.floor(lo/3)*3);topDb=(float)(Math.ceil(hi/3)*3);if(wideScale)bottomDb=Math.min(bottomDb,-18);
        }
        Path curve(Protocol.Band[] b){Path q=new Path();for(int i=0;i<=230;i++){double f=20*Math.exp(LOG*i/230d);float x=fx(f),y=gy(combined(b,f));if(i==0)q.moveTo(x,y);else q.lineTo(x,y);}return q;}
        @Override protected void onDraw(Canvas c){super.onDraw(c);if(right()<=left()||bottom()<=top())return;
            Protocol.Band[] actual=latest==null?null:Protocol.bands(latest.raw),original=showOriginal&&originalOverlay!=null?Protocol.bands(originalOverlay):null;autoRange(actual,original);
            float l=left(),r=right(),t=top(),b=bottom();p.setStyle(Paint.Style.FILL);p.setColor(BG);c.drawRect(l,t,r,b,p);p.setStrokeWidth(Math.max(.6f,dp(.6f)));p.setTextSize(dp(10));
            int step=(topDb-bottomDb>42)?12:(topDb-bottomDb>24)?6:3;
            for(int g=(int)Math.ceil(bottomDb/step)*step;g<=topDb;g+=step){p.setColor(g==0?OUTLINE:SOFT);float y=gy(g);c.drawLine(l,y,r,y,p);p.setColor(MUTED);p.setTextAlign(Paint.Align.RIGHT);c.drawText(g>0?"+"+g:Integer.toString(g),l-dp(4),y+dp(3),p);}
            for(int f:new int[]{20,100,500,1000,5000,12000}){float x=fx(f);p.setColor(SOFT);c.drawLine(x,t,x,b,p);p.setColor(MUTED);p.setTextAlign(f==12000?Paint.Align.RIGHT:Paint.Align.CENTER);c.drawText(f>=1000?(f/1000)+"k":Integer.toString(f),x,b+dp(14),p);}
            p.setTextAlign(Paint.Align.RIGHT);p.setColor(MUTED);c.drawText("Stored Hz",r,b+dp(25),p);
            if(actual!=null&&!isReadback()){p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(dp(1));p.setColor(MUTED);p.setPathEffect(new DashPathEffect(new float[]{dp(3),dp(4)},0));c.drawPath(curve(actual),p);p.setPathEffect(null);}
            if(original!=null){p.setStyle(Paint.Style.STROKE);p.setColor(AMBER);p.setStrokeWidth(dp(1));p.setPathEffect(new DashPathEffect(new float[]{dp(3),dp(3)},0));c.drawPath(curve(original),p);p.setPathEffect(null);}
            Path total=curve(draft),fill=new Path(total);fill.lineTo(r,gy(0));fill.lineTo(l,gy(0));fill.close();p.setColor((ACC&0xffffff)|0x0e000000);p.setStyle(Paint.Style.FILL);c.drawPath(fill,p);p.setColor(ACC);p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(1.35f*getResources().getDisplayMetrics().density);p.setStrokeCap(Paint.Cap.ROUND);c.drawPath(total,p);
            // Nodes indicate individual filter centers/gains; the line is their summed nominal response.
            for(int i=0;i<5;i++){Protocol.Band z=draft[i];float x=fx(z.f),y=gy(z.g/10d);p.setStyle(Paint.Style.FILL);if(i==selectedBand){p.setColor(TONAL);c.drawCircle(x,y,dp(13),p);}
                p.setColor(i==selectedBand?ACC:BG);c.drawCircle(x,y,dp(8),p);p.setStyle(Paint.Style.STROKE);p.setColor(ACC);p.setStrokeWidth(dp(1));c.drawCircle(x,y,dp(8),p);p.setStyle(Paint.Style.FILL);p.setTextAlign(Paint.Align.CENTER);p.setTextSize(dp(9));p.setColor(i==selectedBand? (dark?0xff392713:0xffffffff):ACC);c.drawText(""+(i+1),x,y+dp(3),p);}
        }
        @Override public boolean onTouchEvent(MotionEvent e){if(busy||!viewReady)return false;float x=e.getX(),y=e.getY();
            if(e.getActionMasked()==MotionEvent.ACTION_DOWN){if(x<left()-dp(10)||x>right()+dp(10)||y<top()-dp(10)||y>bottom()+dp(10))return false;int nearest=selectedBand;double best=Double.MAX_VALUE;for(int i=0;i<5;i++){double ds=Math.hypot(x-fx(draft[i].f),y-gy(draft[i].g/10d));if(ds<best){best=ds;nearest=i;}}if(best>dp(34))return false;selectedBand=nearest;dragging=true;getParent().requestDisallowInterceptTouchEvent(true);updateVisual();return true;}
            if(!dragging)return false;if(e.getActionMasked()==MotionEvent.ACTION_MOVE){Protocol.Band z=draft[selectedBand];setOneBand(selectedBand,(int)Math.round(fromX(x)),Math.round(fromY(y)*10)/10d,z.q/1000d);return true;}
            if(e.getActionMasked()==MotionEvent.ACTION_UP||e.getActionMasked()==MotionEvent.ACTION_CANCEL){dragging=false;invalidate();getParent().requestDisallowInterceptTouchEvent(false);performClick();return true;}return true;
        }
        @Override public boolean performClick(){super.performClick();return true;}
    }
    private boolean remembered(String id,Protocol.Snapshot snap){return Protocol.proofMatches(id,snap,db.getString("proof.key",""),db.getString("proof.base",""),db.getString("proof.last",""));}
    private void memorize(String id,Protocol.Snapshot snap,boolean initial)throws Exception{
        String f=Protocol.fingerprint(snap);
        android.content.SharedPreferences.Editor e=db.edit().putString("proof.key",id).putString("proof.last",f);
        if(initial||!id.equals(db.getString("proof.key","")))e.putString("proof.base",f);
        if(!e.commit())throw new Exception("Verified state could not be saved for future read");
    }
    private void readDevice(){if(busy)return;UsbDevice d=Hardware.find(usb);if(d==null){show("Connect the exact EW300 DSP cable",false);buttons();return;}
        if(!usb.hasPermission(d)){
            busy=true;buttons();try{PendingIntent p=PendingIntent.getBroadcast(this,101,new Intent(USB_ACCESS).setPackage(getPackageName()),PendingIntent.FLAG_UPDATE_CURRENT|PendingIntent.FLAG_MUTABLE);usb.requestPermission(d,p);}
            catch(Exception e){busy=false;show(e.getMessage(),false);buttons();}
        }else run("read",d,null);
    }
    private void start(String op,byte[] target){UsbDevice d=Hardware.find(usb);if(busy||d==null||!usb.hasPermission(d)){show("Read the cable again first",false);buttons();return;}run(op,d,target);}
    private void run(String op,UsbDevice d,byte[] target){
        if(busy&&!"read".equals(op))return;busy=true;buttons();show("Communicating with DAC: "+op+"…",true);
        final Protocol.Snapshot old=latest;final String oldKey=key;final boolean alreadyTested=tested;final byte[] previousPreview=Protocol.raw(draft);final String previousName=draftName;final int previousPreset=selectedPreset;
        io.execute(()->{
            Protocol.Snapshot result=null;String m="";boolean ok=false,allow=false,verifiedTest=false;
            String foundKey=null;
            try(Hardware hw=new Hardware(usb,d)){
                foundKey=hw.identity;Protocol.Snapshot before=hw.snapshot();result=before;
                try{hw.checkWritable(before);allow=true;}catch(Exception blocked){m=blocked.getMessage();}
                if("read".equals(op)){ok=true;verifiedTest=allow&&remembered(hw.identity,before)&&!db.contains("pending");m="Read 5 real DAC bands. "+(verifiedTest?"Previously verified settings match.":allow?"Ready for the reversible test.":"Read-only: "+m);}
                else{
                    if(!allow)throw new Exception(m);
                    if(old==null||!hw.identity.equals(oldKey)||!before.same(old))throw new Exception("Hardware state changed since last read; read again before editing");
                    if(db.contains("pending")&&!"undo".equals(op))throw new Exception("A recovery is still pending");
                    if("undo".equals(op)||"restore".equals(op)){
                        String slot="undo".equals(op)?"pending":"original";
                        byte[] wanted=loadBackup(slot,hw.identity);
                        if("restore".equals(op))saveBackup("pending",hw.identity,before.raw);
                        hw.writeRaw(wanted,before);result=hw.snapshot();
                        if(!Arrays.equals(result.raw,wanted)||!before.sameGuard(result))throw new Exception("Restore could not be verified");
                        if(!db.edit().remove("pending").remove("pendingKey").commit())throw new Exception("Recovery verified but backup flag could not be cleared");
                        m="Original snapshot restored and verified";ok=true;verifiedTest=alreadyTested;if(verifiedTest)memorize(hw.identity,result,false);
                    }else{
                        if("test".equals(op)&&Arrays.equals(Protocol.testBand(before.raw),before.raw))throw new Exception("Test target already present; cannot prove a write");
                        if(!db.contains("original"))saveBackup("original",hw.identity,before.raw);
                        else loadBackup("original",hw.identity);
                        saveBackup("pending",hw.identity,before.raw);
                        if("test".equals(op)){
                            hw.writeNewRaw(Protocol.testBand(before.raw),before);Protocol.Snapshot changed=hw.snapshot();
                            hw.writeRaw(before.raw,changed);result=hw.snapshot();
                            if(!before.same(result))throw new Exception("Original test state not verified");
                            memorize(hw.identity,result,true);m="Hardware test PASSED. Original tuning restored. Editing unlocked.";verifiedTest=true;
                        }else if("range".equals(op)){
                            if(!alreadyTested)throw new Exception("Run reversible test first");
                            List<Protocol.Probe> probes=Protocol.rangeProbes(before.raw);
                            if(probes.isEmpty())throw new Exception("No distinct safe probe found");
                            int done=0;StringBuilder report=new StringBuilder();
                            for(Protocol.Probe probe:probes){
                                Protocol.Snapshot current=hw.snapshot();if(!before.same(current))throw new Exception("DAC state changed before range probe");
                                final String progress="Testing "+probe.label+" ("+(done+1)+"/"+probes.size()+")";
                                runOnUiThread(()->{if(!isDestroyed()){lastStatus=progress;statusOk=true;buttons();}});
                                try{
                                    hw.writeNewRaw(probe.raw,current);Protocol.Snapshot changed=hw.snapshot();
                                    if(!Arrays.equals(changed.raw,probe.raw)||!before.sameGuard(changed))throw new Exception("Range probe readback mismatch");
                                    hw.writeRaw(before.raw,changed);result=hw.snapshot();if(!before.same(result))throw new Exception("Range restoration not verified");
                                }catch(Exception failure){
                                    boolean restored=false;
                                    try{Protocol.Snapshot uncertain=hw.snapshot();if(before.sameGuard(uncertain)){hw.checkWritable(uncertain);if(!uncertain.same(before))hw.writeRaw(before.raw,uncertain);restored=before.same(hw.snapshot());}}catch(Exception ignored){}
                                    if(restored&&db.edit().remove("pending").remove("pendingKey").commit())throw new Exception("Range test stopped at "+probe.label+"; previous tuning restored. Read again.");
                                    throw new Exception("Range test stopped at "+probe.label+"; read and recover pending snapshot. "+failure.getMessage());
                                }
                                if(done>0)report.append(", ");report.append(probe.label);done++;
                            }
                            String proof=done+" probes matched and restored: "+report+". Physical maximum unknown.";
                            if(!db.edit().putString("range.key",hw.identity).putString("range.guard",Protocol.guardFingerprint(result)).putString("range.result",proof).commit())throw new Exception("Safe probe readbacks restored but report save failed");
                            m="Safe-range test passed ("+done+" probes); previous tuning restored.";verifiedTest=true;
                        }else{
                            if(!alreadyTested)throw new Exception("Run reversible test first");
                            hw.writeNewRaw(target,before);result=hw.snapshot();if(!Arrays.equals(result.raw,target)||!before.sameGuard(result))throw new Exception("DAC readback did not match");
                            memorize(hw.identity,result,false);m="Applied & verified on DAC. Replug persistence not tested.";verifiedTest=true;
                        }
                        if(!db.edit().remove("pending").remove("pendingKey").commit())throw new Exception("Readback matched but recovery flag could not clear");
                        ok=true;
                    }
                }
            }catch(Exception ex){m=(ex.getMessage()==null?ex.getClass().getSimpleName():ex.getMessage());ok=false;result=null;allow=false;
                if(db.contains("pending"))m+=". Recovery backup retained; read DAC again, then tap Recover.";
            }
            final Protocol.Snapshot back=result;final String note=m,k=foundKey;final boolean good=ok,al=allow,vt=verifiedTest;
            runOnUiThread(()->{if(isDestroyed())return;busy=false;UsbDevice now=Hardware.find(usb);if(now==null||!d.getDeviceName().equals(now.getDeviceName())){latest=null;key=null;qualified=false;tested=false;originalOverlay=null;show("Cable disconnected; read again.",false);updateVisual();buttons();return;}
                latest=back;key=k;connectedDevice=d.getDeviceName();qualified=al;try{originalOverlay=loadBackup("original",key);}catch(Exception ignored){originalOverlay=null;showOriginal=false;}
                tested=good&&al&&(vt||("read".equals(op)&&alreadyTested&&Objects.equals(oldKey,k)&&old!=null&&back!=null&&old.same(back)));
                if(back!=null){render(back);if(good&&("test".equals(op)||"range".equals(op)))setDraft(previousPreview,previousName,previousPreset);if(good&&"apply".equals(op))setDraft(back.raw,previousName,previousPreset);}else{plot.invalidate();}updateVisual();show(note,good);buttons();});
        });
    }
    private void saveBackup(String slot,String identity,byte[] raw)throws Exception{Protocol.validateRaw(raw);if(!db.edit().putString(slot,Protocol.hex(raw)).putString(slot+"Key",identity).commit())throw new Exception("Cannot save recovery data; no write permitted");}
    private byte[] loadBackup(String slot,String identity)throws Exception{
        if(identity==null||!identity.equals(db.getString(slot+"Key","")))throw new Exception("Backup does not match this device");
        byte[] r=Protocol.hex(db.getString(slot,""));Protocol.validateRaw(r);return r;
    }
    @Override protected void onResume(){super.onResume();if(viewReady)buttons();}
    @Override protected void onDestroy(){if(receiver)try{unregisterReceiver(rx);}catch(Exception ignored){}io.shutdown();super.onDestroy();}
}
