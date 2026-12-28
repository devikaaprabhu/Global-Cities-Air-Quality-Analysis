/* SAS OnDemand: home folder is /home/<your user id> */
%let path = /home/&sysuserid/SAS_VAP_assignment;

libname sasvap "&path";

proc import datafile="&path/global_aqi_data.csv"
    out=sasvap.aqi
    dbms=csv
    replace;
    getnames=yes;
    guessingrows=max;
run;

ods graphics on;
ods rtf file="&path/SAS_VAP_output.rtf" style=htmlblue;


title "Structure of the Air Quality Dataset";
proc contents data=sasvap.aqi varnum;
run;

title "First 10 Observations";
proc print data=sasvap.aqi(obs=10);
    var city country region date pm2_5_mean us_aqi_mean aqi_category;
run;

title "Summary Statistics";
proc means data=sasvap.aqi n nmiss mean median std min max skew maxdec=2;
    var pm2_5_mean pm10_mean nitrogen_dioxide_mean ozone_mean us_aqi_mean
        temperature_2m_mean relative_humidity_2m_mean wind_speed_10m_max;
run;


title "PM2.5 by Region";
proc means data=sasvap.aqi n mean median std maxdec=2;
    class region;
    var pm2_5_mean;
run;


title "Frequency of AQI Categories";
proc freq data=sasvap.aqi order=freq;
    tables aqi_category region;
run;


title "Distribution of Daily Mean PM2.5";
proc sgplot data=sasvap.aqi;
    histogram pm2_5_mean / fillattrs=(color=mediumturquoise);
    density pm2_5_mean / type=kernel lineattrs=(color=crimson thickness=2);
run;

title "Average PM2.5 by Region";
proc sgplot data=sasvap.aqi noautolegend;
    hbar region / response=pm2_5_mean stat=mean group=region
                  categoryorder=respdesc datalabel;
    format pm2_5_mean 8.1;
run;

title "PM2.5 by Region (log scale)";
proc sgplot data=sasvap.aqi noautolegend;
    vbox pm2_5_mean / category=region group=region;
    yaxis type=log;
run;

title "Monthly Pattern of PM2.5";
proc sgplot data=sasvap.aqi;
    vline month / response=pm2_5_mean stat=mean markers
                  lineattrs=(color=darkorange thickness=3)
                  markerattrs=(symbol=circlefilled color=purple size=10);
run;

proc means data=sasvap.aqi noprint nway;
    class city;
    var pm2_5_mean wind_speed_10m_max;
    output out=sasvap.city_avg mean=avg_pm25 avg_wind;
run;

title "City Averages: Wind Speed and PM2.5";
proc sgplot data=sasvap.city_avg noautolegend;
    reg x=avg_wind y=avg_pm25 / nomarkers lineattrs=(color=navy thickness=2);
    scatter x=avg_wind y=avg_pm25 / datalabel=city
                  markerattrs=(symbol=circlefilled color=deeppink size=10);
run;


title "One-Sample t-test: Mean PM2.5 vs WHO Guideline of 15";
proc ttest data=sasvap.aqi h0=15 plots=none;
    var pm2_5_mean;
run;

proc sgplot data=sasvap.aqi;
    histogram pm2_5_mean / fillattrs=(color=gold);
    refline 15 / axis=x lineattrs=(color=red thickness=2) label="WHO = 15";
run;

title "Two-Sample t-test: Europe vs South Asia";
proc ttest data=sasvap.aqi plots=none;
    where region in ("Europe", "South Asia");
    class region;
    var pm2_5_mean;
run;

proc sgplot data=sasvap.aqi;
    where region in ("Europe", "South Asia");
    styleattrs datacolors=(dodgerblue orangered);
    histogram pm2_5_mean / group=region transparency=0.4;
run;

data sasvap.aqi2;
    set sasvap.aqi;
    length day_type $7;
    if day_of_week in ("Saturday", "Sunday") then day_type = "Weekend";
    else day_type = "Weekday";
run;

title "Two-Sample t-test: Weekday vs Weekend";
proc ttest data=sasvap.aqi2 plots=none;
    class day_type;
    var pm2_5_mean;
run;

proc sgpanel data=sasvap.aqi2;
    panelby day_type / columns=2 novarname;
    styleattrs datacolors=(mediumorchid limegreen);
    histogram pm2_5_mean / group=day_type;
run;


title "Pearson Correlation of Pollutants and Weather";
proc corr data=sasvap.aqi pearson nosimple;
    var pm2_5_mean pm10_mean nitrogen_dioxide_mean ozone_mean
        temperature_2m_mean relative_humidity_2m_mean wind_speed_10m_max us_aqi_mean;
run;


title "ANOVA: PM2.5 across Regions";
proc glm data=sasvap.aqi plots=none;
    class region;
    model pm2_5_mean = region;
    means region / hovtest=levene welch;
run;
quit;


title "Regression: PM2.5 on Weather Variables";
proc reg data=sasvap.aqi plots=none;
    model pm2_5_mean = temperature_2m_mean relative_humidity_2m_mean
                       wind_speed_10m_max precipitation_sum / vif;
run;
quit;


proc sql outobs=10;
    create table work.top10 as
    select city, country, mean(pm2_5_mean) as avg_pm25 format=8.2
    from sasvap.aqi
    group by city, country
    order by avg_pm25 desc;
quit;

title "Top 10 Most Polluted Cities (Average PM2.5)";
proc print data=work.top10;
run;

proc sgplot data=work.top10 noautolegend;
    hbar city / response=avg_pm25 group=city
                categoryorder=respdesc datalabel;
    xaxis label="Average PM2.5";
run;

title;
ods rtf close;