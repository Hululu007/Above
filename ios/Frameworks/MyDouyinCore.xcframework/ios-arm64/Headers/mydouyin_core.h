#ifndef MYDOUYIN_CORE_H
#define MYDOUYIN_CORE_H

#ifdef __cplusplus
extern "C" {
#endif

char* MyDouyinCoreStart(const char* dataDir, const char* cacheDir, const char* configJSON);
void MyDouyinCoreStop(void);
void MyDouyinCoreTrim(int level);
void MyDouyinCoreSuspend(void);
char* MyDouyinCoreResume(void);
void MyDouyinCoreFreeString(char* s);

#ifdef __cplusplus
}
#endif

#endif
