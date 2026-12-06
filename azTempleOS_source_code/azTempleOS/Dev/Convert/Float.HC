
union Bites{

  F64 f;
  U64 i;

};


U64 FToU(F64 value){
  /* make a union between the floating value and a U64
     and return the U64
   */

  Bites b;
  b.f = value;

  return b.i;
}


F64 UToF(U64 value){
 /* make a union between the unigned integer value and a F64
    and return the F64
  */

  Bites b;
  b.i = value;

  return b.f;
}