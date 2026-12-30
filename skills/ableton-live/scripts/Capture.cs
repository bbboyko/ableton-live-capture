using System;
using System.IO;
using System.Linq;
using System.Text;
using System.Globalization;
using System.Threading;
using System.Windows.Forms;
using System.Security.Cryptography;
using System.Reflection;
[assembly: AssemblyTitle("MCP Capture")]
[assembly: AssemblyDescription("Локальная копия записи Ableton Live для анализа")]
class Capture {
 static readonly string root=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"Captures");
 static string Db(double x){return x==0?"тишина":(20*Math.Log10(x)).ToString("F2",CultureInfo.InvariantCulture)+" dBFS";}
 static string Analyze(string file){
  using(var f=File.OpenRead(file))using(var b=new BinaryReader(f)){
   if(b.ReadUInt32()!=0x46464952)throw new InvalidDataException("Нужен обычный RIFF WAV.");
   b.ReadUInt32();if(b.ReadUInt32()!=0x45564157)throw new InvalidDataException("Не WAV.");
   int format=0,n=0,hz=0,bits=0,align=0;
   while(f.Position+8<=f.Length){
    uint tag=b.ReadUInt32(),size=b.ReadUInt32();long end=f.Position+size;
    if(end>f.Length)throw new IOException("Файл ещё не дописан.");
    if(tag==0x20746d66 && size>=16){
     format=b.ReadUInt16();n=b.ReadUInt16();hz=b.ReadInt32();b.ReadInt32();align=b.ReadUInt16();bits=b.ReadUInt16();
     if(format==65534 && size>=40){f.Position+=8;format=b.ReadUInt16();}
    }
    if(tag==0x61746164){
     if(n<1||n>32||hz<=0||align!=n*(bits/8)||align==0||size==0||size%align!=0)throw new InvalidDataException("Пустой или неполный WAV.");
     if(!(format==1&&(bits==16||bits==24||bits==32)||format==3&&bits==32))throw new InvalidDataException("Поддерживаются PCM 16/24/32 и Float 32.");
     long frames=size/align;var peak=new double[n];var power=new double[n];
     for(long i=0;i<frames;i++)for(int k=0;k<n;k++){
      double x;
      if(format==3)x=b.ReadSingle();
      else if(bits==16)x=b.ReadInt16()/32768.0;
      else if(bits==24)x=(b.ReadByte()|(b.ReadByte()<<8)|(b.ReadSByte()<<16))/8388608.0;
      else x=b.ReadInt32()/2147483648.0;
      if(double.IsNaN(x)||double.IsInfinity(x))throw new InvalidDataException("Некорректное значение в WAV.");
      peak[k]=Math.Max(peak[k],Math.Abs(x));power[k]+=x*x;
     }
     var msg=new StringBuilder();
     msg.AppendFormat(CultureInfo.InvariantCulture,"{0:F3} с, {1} Гц, {2} бит, каналов {3}\r\n",frames/(double)hz,hz,bits,n);
     for(int k=0;k<n;k++)msg.AppendLine((n==2?(k==0?"L":"R"):"Канал "+(k+1))+"   Пик "+Db(peak[k])+"   RMS "+Db(Math.Sqrt(power[k]/frames)));
     return msg.ToString();
    }
    f.Position=end+(size%2);
   }
   throw new InvalidDataException("В файле нет звуковых данных.");
  }
 }
 static string Copy(string source){
  if(!string.Equals(Path.GetExtension(source),".wav",StringComparison.OrdinalIgnoreCase))throw new IOException("Выберите WAV.");
  Directory.CreateDirectory(root);
  var temp=Path.Combine(root,Guid.NewGuid().ToString("N")+".part");
  try{
   FileStream input=null;
   for(int i=0;input==null;i++){
    try{input=new FileStream(source,FileMode.Open,FileAccess.Read,FileShare.Read);}
    catch(IOException e){int code=e.HResult&65535;if(code!=32&&code!=33)throw;if(i>=300)throw new IOException("Live удерживает WAV. Нажмите Edit на записанном клипе и повторите.");Thread.Sleep(300);}
   }
   using(input)using(var output=new FileStream(temp,FileMode.CreateNew,FileAccess.Write)){input.CopyTo(output);}
   string stats=Analyze(temp),hash;
   using(var sha=SHA256.Create())using(var stream=File.OpenRead(temp))hash=BitConverter.ToString(sha.ComputeHash(stream)).Replace("-","").ToLowerInvariant();
   string path=Path.Combine(root,"Mix-"+hash.Substring(0,16)+".wav");
   if(!File.Exists(path))File.Move(temp,path);
   else using(var sha=SHA256.Create())using(var stream=File.OpenRead(path)){
    if(BitConverter.ToString(sha.ComputeHash(stream)).Replace("-","").ToLowerInvariant()!=hash)throw new IOException("Копия с этим именем изменена. Существующий файл сохранён.");
   }
   string report=Path.ChangeExtension(path,"txt");
   if(!File.Exists(report))File.WriteAllText(report,Path.GetFileName(source)+"\r\n"+stats+"SHA256 "+hash+"\r\n",Encoding.UTF8);
   return stats+"\r\n"+path;
  }finally{if(File.Exists(temp))File.Delete(temp);}
 }
 [STAThread]static int Main(string[] args){
  bool quiet=args.Length>0&&args[0]=="--quiet";
  try{
   var paths=args.Skip(quiet?1:0).ToArray();bool auto=paths.Length==0;
   if(auto){
    if(quiet)return 2;
    using(var picker=new OpenFileDialog()){
     picker.Filter="WAV (*.wav)|*.wav";
     picker.Title="Выберите запись Ableton Live";
     if(picker.ShowDialog()!=DialogResult.OK)return 2;
     paths=new[]{picker.FileName};
    }
   }
   foreach(var path in paths){
    string info=Copy(Path.GetFullPath(path));
    if(auto&&!quiet)MessageBox.Show(info,"MCP Capture",MessageBoxButtons.OK,MessageBoxIcon.Information);
   }
   return 0;
  }catch(Exception e){if(!quiet)MessageBox.Show(e.Message,"MCP Capture",MessageBoxButtons.OK,MessageBoxIcon.Warning);return 1;}
 }
}
