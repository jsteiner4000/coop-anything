c () 
{ 
    sed -E 's/(CallFunc_|K2Node_|_ReturnValue|_ImplicitCast|EnhancedInputActionEvent_)//g; s/_(DoubleDouble|PreBool)//g' "$@" | grep -vE "Temp_(real|object|struct)_Variable.* = (Actio|Elaps|Trigg|Sourc|Temp)"
}
fn () 
{ 
    c logs/bp/$1.txt | awk -v n="### $2 " 'index($0,n)==1{p=1;print;next} /^###/{p=0} p' | cut -c1-${3:-300}
}
rng () 
{ 
    c logs/bp/$1.txt | awk -v n="### $2 " -v a=$3 -v b=$4 'index($0,n)==1{p=1;next} /^###/{p=0} p{split($0,q,":"); if(q[1]+0>=a&&q[1]+0<=b)print}' | cut -c1-${5:-260}
}
