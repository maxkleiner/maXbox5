// maXbox5 / maXbox6 Script: Open-Meteo API Real-Time Weather Fetcher & Parser
// Connects to Open-Meteo REST API (https://api.open-meteo.com/v1/forecast),
// retrieves live WMO weather metrics (Temperature, Wind Speed, Weathercode), for Tutor 210
// parses JSON response parameters as RestClient, and renders a GUI Meteo Overview.  🌧️❄️🌤️

program Open_Meteo_Weather_Fetcher2;

const TESTURL='https://api.open-meteo.com/v1/forecast?latitude=46.948000000000&longitude=7.450000000000&current_weather=true&hourly=temperature_2m,relative_humidity_2m,wind_speed_10m';

type
  TCityRecord = record
    Name: string;
    Country: string;
    Lat: Double;
    Lon: Double;
  end;

var
  Form1: TForm;
  CboCity: TComboBox;
  EditLat, EditLon: TEdit;
  BtnFetch, BtnClear, BtnSave: TButton;
  MemoLog: TMemo;
  LblTitle, LblStatus, LblTemp, LblWind, LblCondition: TLabel;
  
  Cities: array[0..8] of TCityRecord;

procedure InitCities;
begin
  Cities[0].Name:= 'Zurich';    Cities[0].Country:='Switzerland'; Cities[0].Lat:= 47.3769; Cities[0].Lon:= 8.5417;
  Cities[1].Name:= 'Berlin';    Cities[1].Country:='Germany';     Cities[1].Lat:= 52.5200; Cities[1].Lon:= 13.4050;
  Cities[2].Name:= 'London';    Cities[2].Country:='United Kingdom'; Cities[2].Lat:= 51.5074; Cities[2].Lon:= -0.1278;
  Cities[3].Name:= 'Tokyo';     Cities[3].Country:='Japan';       Cities[3].Lat:= 35.6762; Cities[3].Lon:= 139.6503;
  Cities[4].Name:= 'New York';  Cities[4].Country:='United States'; Cities[4].Lat:= 40.7128; Cities[4].Lon:= -74.0060;
  Cities[5].Name:= 'Paris';     Cities[5].Country:='France';      Cities[5].Lat:= 48.8566; Cities[5].Lon:= 2.3522;
  Cities[6].Name:= 'Geneva';    Cities[6].Country:='Switzerland'; Cities[6].Lat:= 46.2044; Cities[6].Lon:= 6.1432;
  Cities[7].Name:= 'Rome';      Cities[7].Country:='Italy';       Cities[7].Lat:= 41.9028; Cities[7].Lon:= 12.4964;
  Cities[8].Name:= 'Bern';     Cities[8].Country:='Switzerland'; Cities[8].Lat:= 46.948; Cities[8].Lon:= 7.450;
end;

// Convert WMO Weather Code to human-readable description
function DecodeWMOCode(Code: Integer): string;
begin
  case Code of
    0: Result:= 'Clear Sky (☀️)';
    1: Result:= 'Mainly Clear (🌤️)';
    2: Result:= 'Partly Cloudy (⛅)';
    3: Result:= 'Overcast (☁️)';
    45, 48: Result:= 'Fog / Depositing Rime Fog (🌫️)';
    51, 53, 55: Result:= 'Drizzle: Light/Moderate/Dense (🌧️)';
    56, 57: Result:= 'Freezing Drizzle (🌧️❄️)';
    61: Result:= 'Slight Rain (🌦️)';
    63: Result:= 'Moderate Rain (🌧️)';
    65: Result:= 'Heavy Rain (🌧️🌧️)';
    66, 67: Result:= 'Freezing Rain (🌧️❄️)';
    71: Result:= 'Slight Snow Fall (🌨️)';
    73: Result:= 'Moderate Snow Fall (❄️)';
    75: Result:= 'Heavy Snow Fall (❄️❄️)';
    77: Result:= 'Snow Grains (❄️)';
    80, 81, 82: Result:= 'Rain Showers: Slight/Moderate/Violent (🌦️)';
    85, 86: Result:= 'Snow Showers (🌨️)';
    95: Result:= 'Thunderstorm (🌩️)';
    96, 99: Result:= 'Thunderstorm with Hail (🌩️🧊)';
  else
    Result:= 'Variable Meteo Conditions (Code: ' + IntToStr(Code) + ')';
  end;
end;

function DecodeWMOCodeUtf16(Code: Integer): string;
begin
  case Code of
    0:          Result := 'Clear Sky ' #$2600#$FE0F;                                       // ☀️
    1:          Result := 'Mainly Clear ' #$D83C#$DF24#$FE0F;                              // 🌤️
    2:          Result := 'Partly Cloudy ' #$26C5;                                         // ⛅
    3:          Result := 'Overcast ' #$2601#$FE0F;                                        // ☁️
    45, 48:     Result := 'Fog / Depositing Rime Fog ' #$D83C#$DF2B#$FE0F;                 // 🌫️
    51, 53, 55: Result := 'Drizzle: Light/Moderate/Dense ' #$D83C#$DF27#$FE0F;             // 🌧️
    56, 57:     Result := 'Freezing Drizzle ' #$D83C#$DF27#$FE0F#$2744#$FE0F;              // 🌧️❄️
    61:         Result := 'Slight Rain ' #$D83C#$DF26#$FE0F;                               // 🌦️
    63:         Result := 'Moderate Rain ' #$D83C#$DF27#$FE0F;                             // 🌧️
    65:         Result := 'Heavy Rain ' #$D83C#$DF27#$FE0F#$D83C#$DF27#$FE0F;             // 🌧️🌧️
    66, 67:     Result := 'Freezing Rain ' #$D83C#$DF27#$FE0F#$2744#$FE0F;                 // 🌧️❄️
    71:         Result := 'Slight Snow Fall ' #$D83C#$DF28#$FE0F;                          // 🌨️
    73, 77:     Result := 'Moderate Snow Fall / Grains ' #$2744#$FE0F;                     // ❄️
    75:         Result := 'Heavy Snow Fall ' #$2744#$FE0F#$2744#$FE0F;                     // ❄️❄️
    80:         Result := 'Slight Rain Showers ' #$D83C#$DF26#$FE0F;                       // 🌦️
    81:         Result := 'Moderate Rain Showers ' #$D83C#$DF27#$FE0F;                     // 🌧️
    82:         Result := 'Violent Rain Showers ' #$D83C#$DF27#$FE0F#$D83C#$DF27#$FE0F;    // 🌧️🌧️
    85:         Result := 'Slight Snow Showers ' #$D83C#$DF28#$FE0F;                       // 🌨️
    86:         Result := 'Heavy Snow Showers ' #$2744#$FE0F#$2744#$FE0F;                  // ❄️❄️
    95:         Result := 'Thunderstorm ' #$D83C#$DF29#$FE0F;                              // 🌩️
    96, 99:     Result := 'Thunderstorm with Hail ' #$D83C#$DF29#$FE0F#$D83E#$DDCA;        // 🌩️🧊
  else
    Result := 'Variable Meteo Conditions (Code: ' + IntToStr(Code) + ')';
  end;
end;

// Helper to extract numeric value from JSON string key
function ExtractJsonValue(const Json, Key: string): string;
var
  KeyPos, StartPos, EndPos: Integer;
  SubStr: string;
begin
  Result:= 'N/A';
  KeyPos:= Pos('"' + Key + '":', Json);
  writ('debug json:'+json+' key:'+key);
  if KeyPos = 0 then
    KeyPos:= Pos('"' + Key + '" :', Json);

  if KeyPos > 0 then begin
    StartPos:= KeyPos + Length('"' + Key + '":');
    while (StartPos <= Length(Json)) and (Json[StartPos] in [' ', ':', '"']) do
      Inc(StartPos);
    EndPos:= StartPos;
    while (EndPos <= Length(Json)) and not (Json[EndPos] in [',','}',']','"',' ']) do
      Inc(EndPos);

    SubStr:= Copy(Json, StartPos, EndPos - StartPos);
    Result:= Trim(SubStr);
  end;
end;

// Helper to extract text string from JSON string key
function ExtractJsonString(const Json, Key: string): string;
var
  KeyPos, StartPos, EndPos: Integer;
begin
  Result:= 'N/A';
  KeyPos:= Pos('"' + Key + '":', Json);
  if KeyPos > 0 then begin
    StartPos:= KeyPos + Length('"' + Key + '":');
    while (StartPos <= Length(Json)) and (Json[StartPos] in [' ', ':', '"']) do
      Inc(StartPos);
    EndPos:= StartPos;
    while (EndPos <= Length(Json)) and (Json[EndPos] <> '"') do
      Inc(EndPos);

    Result:= Copy(Json, StartPos, EndPos - StartPos);
  end;
end;

// Extract numeric values (e.g., temperature, windspeed, weathercode)
function ExtractJsonValues(const Json, Key: string): string;
var
  KeyPos, StartPos, EndPos: Integer;
  SubStr: string;
begin
  Result := 'N/A';
  KeyPos := Pos('"' + Key + '":', Json);
  if KeyPos = 0 then
    KeyPos := Pos('"' + Key + '" :', Json);
  writ('debug:'+json+'key:'+key);
  if KeyPos > 0 then begin
    StartPos := KeyPos + Length('"' + Key + '":');
    while (StartPos <= Length(Json)) and (Json[StartPos] in [' ', ':', '"']) do
      Inc(StartPos);
    EndPos := StartPos;
    while (EndPos <= Length(Json)) and not (Json[EndPos] in [',', '}', ']', '"', ' ']) do
      Inc(EndPos);
    SubStr := Copy(Json, StartPos, EndPos - StartPos);
    Result := trimex(SubStr);
  end;
end;

// Extract quoted string values (e.g., "time": "2026-12-06T10:00")
function ExtractJsonStrings(const Json, Key: string): string;
var
  KeyPos, StartPos, EndPos: Integer;
begin
  Result := 'N/A';
  KeyPos := Pos('"' + Key + '":', Json);
  if KeyPos > 0 then begin
    StartPos := KeyPos + Length('"' + Key + '":');
    while (StartPos <= Length(Json)) and (Json[StartPos] in [' ', ':', '"']) do
      Inc(StartPos);
    EndPos := StartPos;
    while (EndPos <= Length(Json)) and (Json[EndPos] <> '"') do
      Inc(EndPos);
    Result := Copy(Json, StartPos, EndPos - StartPos);
  end;
end;
//Usage Example (e.g., Open-Meteo JSON Response):
(*var
  JsonResponse, TempStr, WindStr, TimeStr: string;
  Temperature, WindSpeed: Double;
  WmoCode: Integer;
begin
  // Sample Open-Meteo payload
  JsonResponse := '{"current_weather":{"time":"2026-12-06T10:00","temperature":12.5,"windspeed":15.3,"weathercode":3}}';

  TempStr := ExtractJsonValues(JsonResponse, 'temperature'); // '12.5'
  WindStr := ExtractJsonValues(JsonResponse, 'windspeed');   // '15.3'
  TimeStr := ExtractJsonStrings(JsonResponse, 'time');       // '2026-12-06T10:00'

  Temperature := StrToFloatDef(TempStr, 0.0);
  WindSpeed   := StrToFloatDef(WindStr, 0.0);
  WmoCode     := StrToIntDef(ExtractJsonValue(JsonResponse, 'weathercode'), 0);
end;  *)

function TRestClient6_AskWeather(apiurl: string;
              var TempStr, WindStr, CodeStr, TimeStr, ElevStr: string):string;
begin
  with TRestClient.create(self) do begin
    ConnectionType:= hctWinInet;
    //OnResponse:= @TRestOnResponseEvent2;
    try
      with TMcJsonItem.Create() do begin 
       // asJson:=(Resource('https://api.openweathermap.org/data/2.5/weather?q='+
         //                     loc+'&units=metric&appid='+OWMKEY).get()); 
         asJson:=(Resource(apiurl).get()); 
         //result:= values['latitude'].asstring+
           //       values['current_weather']['temperature'].asstring;   
         elevstr:= values['elevation'].asstring    
         TempStr:= values['current_weather']['temperature'].asstring;  
         WindStr:= values['current_weather']['windspeed'].asstring;  
         codeStr:= values['current_weather']['weathercode'].asstring;   
         Timestr:= values['current_weather']['time'].asstring;        
        //writeln(formatjson(tostring1));
        result:= 'got the meteoparams back:'+DateTimeToINetDateTimeStr( now);
        free;
      end;
    finally
      Free;
    except  
      writeln('AOM_Except:'+ExceptiontoString(exceptiontype,exceptionparam));
    end; 
  end; //with   
end; 

// HTTP GET Request using WinInet / HttpGET in maXbox
function FetchOpenMeteoJson(Lat, Lon: Double): string;
var
  ApiUrl: string;
  LatStr, LonStr: string;
begin
  LatStr:= FloatToStr(Lat);
  LonStr:= FloatToStr(Lon);
  // Open-Meteo REST Endpoint
  ApiUrl:= 'https://api.open-meteo.com/v1/forecast?latitude=' + LatStr + 
            '&longitude=' + LonStr + 
            '&current_weather=true&hourly=temperature_2m,relative_humidity_2m,wind_speed_10m';
            
  MemoLog.Lines.Add('Connecting to Open-Meteo REST API...');
  MemoLog.Lines.Add('URL: ' + ApiUrl);
  writ('debug URL: ' + ApiUrl); 
  
  try
    // In maXbox environment, GetHTTP / GetURLAsString / HttpGet fetches web contents
    //Result:= GetURLAsString(ApiUrl);
    Result:= httpGetDirect2(ApiUrl);
   {with TRestClient.create(self) do begin
     ConnectionType:= hctWinInet;
     result:=(Resource(apiurl).get()); 
    free; end;   }
  except
    Result:= '{"error": true, "reason": "HTTP Connection Failed"}';
  end;
end;

procedure OnCityChange(Sender: TObject);
var
  Idx: Integer;
begin
  Idx:= CboCity.ItemIndex;
  if (Idx >= 0) and (Idx <= 8) then begin
    EditLat.Text:= FloatToStr(Cities[Idx].Lat);
    EditLon.Text:= FloatToStr(Cities[Idx].Lon);
  end;
end;

procedure ExecuteFetchWeather(Sender: TObject);
var
  LatVal, LonVal: Double;
  JsonResponse, JsonResponse2: string;
  TempStr, WindStr, CodeStr, TimeStr, ElevStr: string;
  WmoCode, apos: Integer;
  CityName: string;
begin
  CityName:= CboCity.Text;
  try
    LatVal:= StrToFloat(EditLat.Text);
    LonVal:= StrToFloat(EditLon.Text);
  except
    ShowMessage('Please enter valid numeric Latitude and Longitude values.');
    Exit;
  end;

  MemoLog.Clear;
  MemoLog.Lines.Add('=======================================================================');
  MemoLog.Lines.Add('                   OPEN-METEO REST API WEATHER REPORT');
  MemoLog.Lines.Add('=======================================================================');
  MemoLog.Lines.Add('Target City: ' + CityName + ' (Lat: ' + FloatToStr(LatVal) + ', Lon: ' + FloatToStr(LonVal) + ')');
  MemoLog.Lines.Add('API Provider: Open-Meteo (https://open-meteo.com)');
  MemoLog.Lines.Add('-----------------------------------------------------------------------');

  // Perform API Fetch
  JsonResponse:= ' ';
  JsonResponse:= utf8toansi(FetchOpenMeteoJson(LatVal, LonVal));
  writ(jsonresponse)

  if Pos('error', JsonResponse) > 0 then begin
    MemoLog.Lines.Add('');
    MemoLog.Lines.Add('RAW JSON RESPONSE RECEIVED:');
    MemoLog.Lines.Add(JsonResponse);
    MemoLog.Lines.Add('');
    MemoLog.Lines.Add('Note: If running in an offline sandbox, API requests require internet connectivity.');
  end else begin
    MemoLog.Lines.Add('HTTP 200 OK — Data retrieved successfully.');
  end;
  //writ('pos: '+itoa(Pos('current_weather":', JsonResponse)));
  //JsonResponse:= SubStr(JsonResponse, Pos('"current_weather:"', JsonResponse),'hourly_units');
  //U/JsonResponse:= ExtractSubstr(const S:Str; var Pos: Int; const Delims: TCharSet):Str;
  //apos:= Pos('"current_weather:"', JsonResponse2);
  //JsonResponse:= ExtractSubstr(JsonResponse,apos, ['}']);
  //ALCopyStr(const aSourceString: Ansistr; aStart, aLength: Int): Ansistr
  //jsonresponse:= ALCopyStr(JsonResponse, apos+10, apos+100)
  //ElevStr:= ExtractJsonValue(JsonResponse, 'elevation');
  //jsonresponse:= Copy(JsonResponse, 330, 178); // Extracts 'current_weather'  bug to fix direct pos?!
  //writ('pos: '+itoa(Pos('current_weather":', JsonResponse)));
 
 // Extract Key Parameters
  
   //writ(TRestClient6_AskWeather(TESTURL, TempStr,WindStr,CodeStr,TimeStr,ElevStr));
   with TMcJsonItem.Create() do begin 
       // asJson:=(Resource('https://api.openweathermap.org/data/2.5/weather?q='+
         //                     loc+'&units=metric&appid='+OWMKEY).get()); 
       asJson:=(jsonresponse); 
       elevstr:= values['elevation'].asstring    
       TempStr:= values['current_weather']['temperature'].asstring;  
       WindStr:= values['current_weather']['windspeed'].asstring;  
       codeStr:= values['current_weather']['weathercode'].asstring;   
       Timestr:= values['current_weather']['time'].asstring;  //}      
       //writeln(formatjson(jsonresponse));
       writ( 'got the meteoparams back:'+DateTimeToINetDateTimeStr( now));
       free;
    end;
   
 (*  TempStr:= ExtractJsonValue(JsonResponse, 'temperature');
  writ('debug tempstr:'+tempstr)
  WindStr:= ExtractJsonValue(JsonResponse, 'windspeed');
  CodeStr:= ExtractJsonValue(JsonResponse, 'weathercode');
  TimeStr:= ExtractJsonString(JsonResponse, 'time');
  //ElevStr:= ExtractJsonValue(JsonResponse, 'elevation');   *)

  if CodeStr <> 'N/A' then
    WmoCode:= StrToIntDef(CodeStr, 0)
  else
    WmoCode:= 0;

  // Update Telemetry Labels
  LblTemp.Caption:= 'Temperature: ' + TempStr + ' °C';
  LblWind.Caption:= 'Wind Speed: ' + WindStr + ' km/h';
  LblCondition.Caption:= 'Condition: ' + DecodeWMOCodeUTF16(WmoCode);
  LblStatus.Caption:= 'Last Updated: ' + TimeStr + ' | Elevation: ' + ElevStr + ' m';

  MemoLog.Lines.Add('-----------------------------------------------------------------------');
  MemoLog.Lines.Add('PARSED METEO METRICS:');
  MemoLog.Lines.Add('  • Time Stamp:   ' + TimeStr);
  MemoLog.Lines.Add('  • Temperature:  ' + TempStr + ' °C');
  MemoLog.Lines.Add('  • Wind Speed:   ' + WindStr + ' km/h');
  MemoLog.Lines.Add('  • WMO Code:     ' + CodeStr + ' -> ' + DecodeWMOCodeUTF16(WmoCode));
  MemoLog.Lines.Add('  • Elevation:    ' + ElevStr + ' meters above sea level');
  MemoLog.Lines.Add('-----------------------------------------------------------------------');
  MemoLog.Lines.Add('RAW JSON PAYLOAD:');
  MemoLog.Lines.Add((JsonResponse));
  MemoLog.Lines.Add('=======================================================================');
end;

procedure ClearLog(Sender: TObject);
begin
  MemoLog.Clear;
  MemoLog.Lines.Add('Ready. Select a city or enter coordinates and click "Fetch Weather Data".');
end;

procedure SaveReport(Sender: TObject);
begin
  MemoLog.Lines.SaveToFile('open_meteo_weather_report.txt');
  ShowMessage('Weather report saved to open_meteo_weather_report.txt');
end;

procedure BuildMeteoForm;
var i: Integer;
begin
  InitCities;
  Application.Initialize;

  Form1:= TForm.Create(Application);
  Form1.Caption:= 'maXbox Weather Analytics: Open-Meteo REST API Client';
  Form1.SetBounds(100, 80, 950, 665);
  Form1.Position:= poScreenCenter;
  Form1.Color:= RGB(15, 23, 42);

  LblTitle:= TLabel.Create(Form1); LblTitle.Parent:= Form1;
  LblTitle.SetBounds(20, 14, 840, 26);
  LblTitle.Caption:= 'Open-Meteo REST API: Live Weather & Meteorological Data Fetcher';
  LblTitle.Font.Name:= 'Arial'; LblTitle.Font.Size:= 11; LblTitle.Font.Style2:= fsBold2;
  LblTitle.Font.Color:= RGB(241, 245, 249);

  // City Selector Dropdown
  CboCity:= TComboBox.Create(Form1); CboCity.Parent:= Form1;
  CboCity.SetBounds(20, 48, 180, 28);
  for i:= 0 to 8 do
    CboCity.Items.Add(Cities[i].Name + ' (' + Cities[i].Country + ')');
  CboCity.ItemIndex:= 0;
  CboCity.OnChange:= @OnCityChange;

  EditLat:= TEdit.Create(Form1); EditLat.Parent:= Form1;
  EditLat.SetBounds(210, 48, 90, 28); EditLat.Text:= '47.3769';
  EditLon:= TEdit.Create(Form1); EditLon.Parent:= Form1;
  EditLon.SetBounds(310, 48, 90, 28); EditLon.Text:= '8.5417';

  BtnFetch:= TButton.Create(Form1); BtnFetch.Parent:= Form1;
  BtnFetch.SetBounds(450, 46, 160, 32);
  BtnFetch.Caption:= 'Fetch Weather Data';
  BtnFetch.OnClick:= @ExecuteFetchWeather;

  BtnClear:= TButton.Create(Form1); BtnClear.Parent:= Form1;
  BtnClear.SetBounds(620, 46, 110, 32);
  BtnClear.Caption:= '&Clear';
  BtnClear.OnClick:= @ClearLog;
  BtnSave:= TButton.Create(Form1); BtnSave.Parent:= Form1;
  BtnSave.SetBounds(740, 46, 140, 32);
  BtnSave.Caption:= 'Save Report';
  BtnSave.OnClick:= @SaveReport;

  // Key Metric Cards
  LblTemp:= TLabel.Create(Form1); LblTemp.Parent:= Form1;
  LblTemp.SetBounds(20, 92, 260, 22);
  LblTemp.Caption:= 'Temperature: -- °C';
  LblTemp.Font.Name:= 'Arial'; LblTemp.Font.Size:= 10; LblTemp.Font.Style2:= fsBold2;
  LblTemp.Font.Color:= RGB(56, 189, 248);

  LblWind:= TLabel.Create(Form1); LblWind.Parent:= Form1;
  LblWind.SetBounds(290, 92, 240, 22);
  LblWind.Caption:= 'Wind Speed: -- km/h';
  LblWind.Font.Name:= 'Arial'; LblWind.Font.Size:= 10; LblWind.Font.Style2:= fsBold2;
  LblWind.Font.Color:= RGB(74, 222, 128);
  LblCondition:= TLabel.Create(Form1); LblCondition.Parent:= Form1;
  LblCondition.SetBounds(540, 92, 300, 22);
  LblCondition.Caption:= 'Condition: Select city & click Fetch';
  LblCondition.Font.Name:= 'Arial'; LblCondition.Font.Size:= 10; LblCondition.Font.Style2:= fsBold2;
  LblCondition.Font.Color:= RGB(251, 146, 60);

  // Memo Log Display
  MemoLog:= TMemo.Create(Form1); MemoLog.Parent:= Form1;
  MemoLog.SetBounds(20, 126, 870, 440);
  MemoLog.Font.Name:= 'Courier New'; MemoLog.Font.Size:= 9;
  MemoLog.Color:= RGB(30, 41, 59); MemoLog.Font.Color:= RGB(226, 232, 240);
  MemoLog.ScrollBars:= ssBoth;

  LblStatus:= TLabel.Create(Form1); LblStatus.Parent:= Form1;
  LblStatus.SetBounds(20, 576, 820, 20);
  LblStatus.Caption:= 'Status: Ready | Open-Meteo REST API Client';
  LblStatus.Font.Color:= RGB(148, 163, 184);

  ClearLog(nil);
  Form1.ShowModal;
  Form1.Free;
end;

begin
   writeln(#$d83d#$de42); 
   writeln('metro:'#$5730#$4E0B#$9244);
   writ('Clear Sky ' #$2600#$FE0F);     
   writ('Partly Cloudy ' #$26c5);   
   maxform1.setconsole;
   BuildMeteoForm();
 // writ(TRestClient6_AskWeather(TESTURL));
  // openWeb('https://raw.githack.com/maxkleiner/maXbox5/main/assets/weatherstation.htm')
end.


How the Script Works
Open-Meteo REST Endpoint Integration: Sends an HTTP GET request to the Open-Meteo REST API:
https://api.open-meteo.com/v1/forecast?latitude={LAT}&longitude={LON}&current_weather=true&hourly=temperature_2m,
relative_humidity_2m,wind_speed_10m
Pre-configured City Coordinates: Includes quick-select coordinates for major cities (Zurich, 
Geneva, Berlin, London, Paris, New York, Tokyo, Rome) 
as well as custom Latitude / Longitude input fields.
JSON Parameter Extraction: 
 Parses key meteorological parameters directly from the JSON payload:
 temperature: Current ambient temperature in °C.
 windspeed: Current wind speed in km/h.
 weathercode: WMO weather code.
 time: Forecast/measurement timestamp.
 elevation: Location altitude in meters above sea level.
WMO Weather Code Interpreter: 
 Maps WMO codes to human-readable weather descriptions (e.g., Code 0 = Clear Sky, Code 3 = Overcast, 
 Code 61 = Rain, Code 95 = Thunderstorm).
How to Run in maXbox
Open open_meteo_weather_fetcher.pas from your Studio panel.
Copy and paste the Object Pascal script into maXbox5 or maXbox6.
Press F9 (or click Run) to open the GUI application form.
Select a city or enter coordinates, then click Fetch Weather Data to request and display the meteo report!

In **maXbox** (and Object Pascal / Delphi), Unicode characters and emojis can be represented using **UTF-16 hex literals** (`#$XXXX`). 

Because basic symbols (like ☀️ or ⛅) reside in the Basic Multilingual Plane (BMP), they require a single 16-bit code unit (`#$2600`). 
Supplementary characters like weather emojis (🌤️, 🌧️, 🌩️) require **UTF-16 surrogate pairs** (High Surrogate `#$D83C` + Low Surrogate `#$DFXX`).

---

### **WMO Weather Code UTF-16 Mapping Table**

| WMO Code | Weather Condition | Emoji | Pascal UTF-16 Hex Literal |
| :--- | :--- | :---: | :--- |
| **0** | Clear Sky | ☀️ | `#$2600#$FE0F` |
| **1** | Mainly Clear | 🌤️ | `#$D83C#$DF24#$FE0F` |
| **2** | Partly Cloudy | ⛅ | `#$26C5` |
| **3** | Overcast | ☁️ | `#$2601#$FE0F` |
| **45, 48** | Fog / Rime Fog | 🌫️ | `#$D83C#$DF2B#$FE0F` |
| **51, 53, 55** | Drizzle (Light/Moderate/Dense) | 🌧️ | `#$D83C#$DF27#$FE0F` |
| **56, 57** | Freezing Drizzle | 🌧️❄️ | `#$D83C#$DF27#$FE0F#$2744#$FE0F` |
| **61** | Slight Rain | 🌦️ | `#$D83C#$DF26#$FE0F` |
| **63** | Moderate Rain | 🌧️ | `#$D83C#$DF27#$FE0F` |
| **65** | Heavy Rain | 🌧️🌧️ | `#$D83C#$DF27#$FE0F#$D83C#$DF27#$FE0F` |
| **66, 67** | Freezing Rain | 🌧️❄️ | `#$D83C#$DF27#$FE0F#$2744#$FE0F` |
| **71** | Slight Snow Fall | 🌨️ | `#$D83C#$DF28#$FE0F` |
| **73, 77** | Moderate Snow / Grains | ❄️ | `#$2744#$FE0F` |
| **75** | Heavy Snow Fall | ❄️❄️ | `#$2744#$FE0F#$2744#$FE0F` |
| **80** | Slight Rain Showers | 🌦️ | `#$D83C#$DF26#$FE0F` |
| **81** | Moderate Rain Showers | 🌧️ | `#$D83C#$DF27#$FE0F` |
| **82** | Violent Rain Showers | 🌧️🌧️ | `#$D83C#$DF27#$FE0F#$D83C#$DF27#$FE0F` |
| **85** | Slight Snow Showers | 🌨️ | `#$D83C#$DF28#$FE0F` |
| **86** | Heavy Snow Showers | ❄️❄️ | `#$2744#$FE0F#$2744#$FE0F` |
| **95** | Thunderstorm | 🌩️ | `#$D83C#$DF29#$FE0F` |
| **96, 99** | Thunderstorm with Hail | 🌩️🧊 | `#$D83C#$DF29#$FE0F#$D83E#$DDCA` |

---

### **maXbox Pascal Function Implementation**

You can paste this function directly into your maXbox script to convert raw WMO integer codes into UTF-16 weather string descriptions:

```pascal
function DecodeWMOCodeUtf16(Code: Integer): string;
begin
  case Code of
    0:          Result := 'Clear Sky ' + #$2600#$FE0F;                                              // ☀️
    1:          Result := 'Mainly Clear ' + #$D83C#$DF24#$FE0F;                                      // 🌤️
    2:          Result := 'Partly Cloudy ' + #$26C5;                                                // ⛅
    3:          Result := 'Overcast ' + #$2601#$FE0F;                                               // ☁️
    45, 48:     Result := 'Fog / Depositing Rime Fog ' + #$D83C#$DF2B#$FE0F;                        // 🌫️
    51, 53, 55: Result := 'Drizzle: Light/Moderate/Dense ' + #$D83C#$DF27#$FE0F;                   // 🌧️
    56, 57:     Result := 'Freezing Drizzle ' + #$D83C#$DF27#$FE0F#$2744#$FE0F;                      // 🌧️❄️
    61:         Result := 'Slight Rain ' + #$D83C#$DF26#$FE0F;                                      // 🌦️
    63:         Result := 'Moderate Rain ' + #$D83C#$DF27#$FE0F;                                    // 🌧️
    65:         Result := 'Heavy Rain ' + #$D83C#$DF27#$FE0F#$D83C#$DF27#$FE0F;                     // 🌧️🌧️
    66, 67:     Result := 'Freezing Rain ' + #$D83C#$DF27#$FE0F#$2744#$FE0F;                        // 🌧️❄️
    71:         Result := 'Slight Snow Fall ' + #$D83C#$DF28#$FE0F;                                 // 🌨️
    73, 77:     Result := 'Moderate Snow Fall / Grains ' + #$2744#$FE0F;                            // ❄️
    75:         Result := 'Heavy Snow Fall ' + #$2744#$FE0F#$2744#$FE0F;                            // ❄️❄️
    80:         Result := 'Slight Rain Showers ' + #$D83C#$DF26#$FE0F;                              // 🌦️
    81:         Result := 'Moderate Rain Showers ' + #$D83C#$DF27#$FE0F;                            // 🌧️
    82:         Result := 'Violent Rain Showers ' + #$D83C#$DF27#$FE0F#$D83C#$DF27#$FE0F;           // 🌧️🌧️
    85:         Result := 'Slight Snow Showers ' + #$D83C#$DF28#$FE0F;                              // 🌨️
    86:         Result := 'Heavy Snow Showers ' + #$2744#$FE0F#$2744#$FE0F;                         // ❄️❄️
    95:         Result := 'Thunderstorm ' + #$D83C#$DF29#$FE0F;                                     // 🌩️
    96, 99:     Result := 'Thunderstorm with Hail ' + #$D83C#$DF29#$FE0F#$D83E#$DDCA;               // 🌩️🧊
  else
    Result := 'Variable Meteo Conditions (Code: ' + IntToStr(Code) + ')';
  end;
end;
```

🌡️ I can help you update your `open_meteo_weather_fetcher.pas` script to integrate these UTF-16 literals into the live GUI output!