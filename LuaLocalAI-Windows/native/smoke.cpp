#include <cstdio>
extern "C" int ai_load(const char *);
extern "C" const char *ai_error();
extern "C" const char *ai_chat(const char **,const char **,int,int,int,float);
extern "C" void ai_reset_cancel();
int main(int argc,char **argv){
 if(argc!=2) return 2;
 if(!ai_load(argv[1])) {std::fprintf(stderr,"Load: %s\n",ai_error()); return 1;}
 const char *roles[]={"system","user"};
 const char *texts[]={"Answer briefly.","What is two plus two?"};
 ai_reset_cancel(); const char *r=ai_chat(roles,texts,2,2,32,0.0f);
 if(!r||!*r){std::fprintf(stderr,"Inference: %s\n",ai_error()); return 1;}
 std::printf("Model output: %s\n",r); return 0;
}
