Step update mikhmon v3 konfig from ros v 6 to ros v7

1. buka folder mikhmon server di pc 
	\Mikhmonv3\mikhmon\hotspot

2. copy & paste 2 file berikut ke dalam folder di atas
	- adduserprofile.php
	- adduserprofilebyname.php

3. buka mikhmon server
	- masuk menu user profile
	- buka profile yg mau di update
	- klik save

4. buka mikrotik
	- cek pada ip/hotspot/user-profile ( script on login sudah terupdate)
	- cek system/scheduler/ (script sudah terupdate sesuai profile)

5. pada titik ini harusnya user hotspot expire existing di mikrotik, akan terhapus otomatis.

6. kalau masih belum bisa, kita lakukan cek script
	- system/script
	- buat script baru dengan nama "cek user expire"
	- paste script di bawah ini ( jangan dengan sama dengannya, itu pembatas)
====================================================================
		:local dateint do={
	:local montharray ( "01","02","03","04","05","06","07","08","09","10","11","12" );
	:local days [ :pick $d 8 10 ];
	:local month [ :pick $d 5 7 ];
	:local year [ :pick $d 0 4 ];
	:local monthint ([ :find $montharray $month]);
	:local month ($monthint + 1);
	:if ( [len $month] = 1) do={
		:local zero ("0");
		:return [:tonum ("$year$zero$month$days")];
	} else={
		:return [:tonum ("$year$month$days")];
	}
	};

:local timeint do={
	:local hours [ :pick $t 0 2 ];
	:local minutes [ :pick $t 3 5 ];
	:return ($hours * 60 + $minutes) ;
	};

:local date [ /system clock get date ];
:local time [ /system clock get time ];
:local today [$dateint d=$date] ;
:local curtime [$timeint t=$time] ;

:foreach i in [ /ip hotspot user find where profile="2K/12-Jam" ] do={
	:local comment [ /ip hotspot user get $i comment];
	:local name [ /ip hotspot user get $i name];
	:local gettime [:pic $comment 11 19];
	:if ([:pic $comment 4] = "-" and [:pic $comment 7] = "-") do={
		:local expd [$dateint d=$comment] ;
		:local expt [$timeint t=$gettime] ;
		:if (($expd < $today and $expt < $curtime) or ($expd < $today and $expt > $curtime) or ($expd = $today and $expt < $curtime)) do={
		[ log warning $name
		/ip hotspot user remove $i ];
		[ /ip hotspot active remove [find where user=$name] ];
		}
	}
}
======================================================================

7. RUN SCRIPT di atas, lalu cek pada LOG di mikrotik ( kalau muncul user warna biru di log, berarti dia user yang sudah expire, kalau tidak muncul log apapun berarti tidak ada user yg expire di mikrotik)

( final note, pastikan user expire existing di mikrotik, komen nya adalah sesuai penulisan ros v7 & mikhmon => "2024-11-30 16:16:25" tanpa tanda petik dan tidak ada huruf "X" )
