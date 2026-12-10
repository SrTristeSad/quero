#include "llama.h"
#include <algorithm>
#include <atomic>
#include <string>
#include <vector>
#include <memory>
#include <stdexcept>
#include <mutex>
#ifdef _WIN32
#define API extern "C" __declspec(dllexport)
#else
#define API extern "C" __attribute__((visibility("default")))
#endif
static llama_model *model = nullptr;
static std::string answer, error;
static std::once_flag init;
static std::atomic<bool> cancelled{false};
API const char *ai_error() { return error.c_str(); }
API void ai_cancel() { cancelled.store(true); }
API void ai_reset_cancel() { cancelled.store(false); }
API int ai_load(const char *path) {
 error.clear();
 try {
  if (model) return 1;
  std::call_once(init, [] { llama_backend_init(); });
  auto p = llama_model_default_params(); p.n_gpu_layers = 0;
  model = llama_model_load_from_file(path,p);
  if (!model) throw std::runtime_error("Nao foi possivel carregar o GGUF.");
  return 1;
 } catch (const std::exception &e) { error=e.what(); return 0; }
}
API const char *ai_chat(const char **roles,const char **texts,int count,int threads,int max_new,float temp) {
 error.clear(); answer.clear();
 try {
  if (!model) throw std::runtime_error("Modelo nao carregado.");
  if (count < 1 || !roles || !texts) throw std::runtime_error("Conversa vazia.");
  auto *vocab=llama_model_get_vocab(model);
  const char *tmpl=llama_model_chat_template(model,nullptr);
  if (!tmpl) throw std::runtime_error("Modelo sem template de conversa.");
  max_new=std::clamp(max_new,32,512);
  std::vector<llama_chat_message> msgs;
  for(int i=0;i<count;i++) msgs.push_back({roles[i],texts[i]});
  std::vector<llama_token> tokens;
  for (;;) {
   int n=llama_chat_apply_template(tmpl,msgs.data(),msgs.size(),true,nullptr,0);
   if(n<=0) throw std::runtime_error("Template de conversa nao suportado.");
   std::vector<char> prompt(n+1);
   int written=llama_chat_apply_template(tmpl,msgs.data(),msgs.size(),true,prompt.data(),prompt.size());
   if(written<0 || written>n) throw std::runtime_error("Falha ao preparar conversa.");
   int size=llama_tokenize(vocab,prompt.data(),written,nullptr,0,false,true);
   if(size>=0) throw std::runtime_error("Falha ao medir tokens.");
   tokens.resize(-size);
   size=llama_tokenize(vocab,prompt.data(),written,tokens.data(),tokens.size(),false,true);
   if(size<=0) throw std::runtime_error("Falha ao tokenizar.");
   tokens.resize(size);
   if(size+max_new<=2048) break;
   size_t first=std::string(msgs.front().role)=="system"?1:0;
   if(msgs.size()<=first+2) throw std::runtime_error("Mensagem muito longa para o contexto de 2048 tokens.");
   msgs.erase(msgs.begin()+first,msgs.begin()+first+2);
  }
  auto cp=llama_context_default_params(); cp.n_ctx=2048; cp.n_batch=2048; cp.n_ubatch=128;
  cp.n_threads=cp.n_threads_batch=std::clamp(threads,1,16);
  std::unique_ptr<llama_context,decltype(&llama_free)> ctx(llama_init_from_model(model,cp),llama_free);
  if(!ctx) throw std::runtime_error("Memoria insuficiente para o contexto.");
  std::unique_ptr<llama_sampler,decltype(&llama_sampler_free)> sampler(llama_sampler_chain_init(llama_sampler_chain_default_params()),llama_sampler_free);
  if(temp<=0) llama_sampler_chain_add(sampler.get(),llama_sampler_init_greedy());
  else { llama_sampler_chain_add(sampler.get(),llama_sampler_init_penalties(llama_vocab_n_tokens(vocab),64,1.05f,0.0f,0.0f)); llama_sampler_chain_add(sampler.get(),llama_sampler_init_top_k(50)); llama_sampler_chain_add(sampler.get(),llama_sampler_init_temp(temp)); llama_sampler_chain_add(sampler.get(),llama_sampler_init_dist(LLAMA_DEFAULT_SEED)); }
  if(cancelled.load()) return answer.c_str();
  auto batch=llama_batch_get_one(tokens.data(),tokens.size());
  if(llama_decode(ctx.get(),batch)!=0) throw std::runtime_error("Falha ao processar contexto.");
  for(int i=0;i<max_new&&!cancelled.load();i++) {
   auto token=llama_sampler_sample(sampler.get(),ctx.get(),-1);
   if(llama_vocab_is_eog(vocab,token)) break;
   char buf[256]; int n=llama_token_to_piece(vocab,token,buf,sizeof(buf),0,false);
   if(n<0) { std::vector<char> b(-n); n=llama_token_to_piece(vocab,token,b.data(),b.size(),0,false); if(n>0) answer.append(b.data(),n); }
   else if(n>0) answer.append(buf,n);
   if(i+1<max_new && !cancelled.load() && llama_decode(ctx.get(),llama_batch_get_one(&token,1))!=0) throw std::runtime_error("Falha durante a geracao.");
  }
  return answer.c_str();
 } catch(const std::exception &e) { error=e.what(); return nullptr; }
}
