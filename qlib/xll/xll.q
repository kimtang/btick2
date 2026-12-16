
d)lib %btick2%/qlib/xll/xll.q
 Library for working with the lib xll
 q).import.module`xll 
 q).import.module`btick2.xll
 q).import.module"btick2/qlib/xll/xll.q"

.import.require`rlang;

.xll.summary:{} 

d).xll.summary 
 Give a summary of this function
 q) xll.summary[] 


.xll.init:{"r" @'.bt.print["library(%0)"]@'`$("openxlsx";"basictabler");}