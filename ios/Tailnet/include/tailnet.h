// What Swift sees of the Tailscale node (see ../export.go). Returned texts are
// UTF-8 and have to be given back with TailnetFree; empty = no error.
#ifndef TAILNET_H
#define TAILNET_H

char *TailnetStart(const char *dir, const char *host, const char *control);
char *TailnetStatus(void);
char *TailnetWake(void);
char *TailnetLogin(void);
char *TailnetForget(const char *dir);
void TailnetStop(void);
void TailnetFree(char *text);

#endif
