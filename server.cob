*> ============================================================================
*> CURSED-SERVER — an HTTP server written in COBOL (b. 1959), one connection
*> per process, dispatched by socat. Deployed on Limelite Deploy in 2026.
*> Grace Hopper, please look away.
*> ============================================================================
identification division.
program-id. CURSED-SERVER.

data division.
working-storage section.
01 ws-line          pic x(2048).
01 ws-request       pic x(2048).
01 ws-line-count    pic 99    value 0.
01 ws-done          pic 9     value 0.
01 ws-health        pic 99    value 0.
01 ws-cr            pic x     value x"0D".

procedure division.
main-section.
    *> --- read HTTP request headers until the blank line (or give up) ------
    move spaces to ws-request
    perform until ws-done = 1 or ws-line-count > 40
        move spaces to ws-line
        accept ws-line
        add 1 to ws-line-count
        if ws-line-count = 1
            move ws-line to ws-request
        end-if
        if ws-line = spaces or ws-line = ws-cr
            move 1 to ws-done
        end-if
    end-perform

    *> --- route: /api/health gets JSON, everything else gets the shrine ----
    inspect ws-request tallying ws-health for all "/api/health"

    if ws-health > 0
        display "HTTP/1.1 200 OK" ws-cr
        display "Content-Type: application/json" ws-cr
        display "X-Powered-By: GnuCOBOL + socat" ws-cr
        display "X-Stack-Born: 1959" ws-cr
        display "Connection: close" ws-cr
        display ws-cr
        display '{"status":"ok","language":"COBOL","born":1959,'
        display ' "dispatcher":"socat","platform":"Limelite Deploy",'
        display ' "regrets":"none"}'
    else
        display "HTTP/1.1 200 OK" ws-cr
        display "Content-Type: text/html; charset=utf-8" ws-cr
        display "X-Powered-By: GnuCOBOL + socat" ws-cr
        display "X-Stack-Born: 1959" ws-cr
        display "Connection: close" ws-cr
        display ws-cr
        display "<!doctype html><html><head><title>COBOL LIVES</title>"
        display "<style>body{background:#001b00;color:#33ff33;"
        display "font-family:monospace;padding:3rem;line-height:1.5}"
        display "pre{font-size:14px}</style></head><body>"
        display "<pre>"
        display " ██████╗ ██████╗ ██████╗  ██████╗ ██╗     "
        display "██╔════╝██╔═══██╗██╔══██╗██╔═══██╗██║     "
        display "██║     ██║   ██║██████╔╝██║   ██║██║     "
        display "██║     ██║   ██║██╔══██╗██║   ██║██║     "
        display "╚██████╗╚██████╔╝██████╔╝╚██████╔╝███████╗"
        display " ╚═════╝ ╚═════╝ ╚═════╝  ╚═════╝ ╚══════╝"
        display "</pre>"
        display "<h1>This page was served by COBOL.</h1>"
        display "<p>Yes, really. A language designed in 1959 for payroll"
        display " batch jobs on mainframes is answering your HTTP request,"
        display " one fork()ed process per connection, dispatched by socat,"
        display " inside a Docker container, built by Limelite Deploy's"
        display " build host, pulled from ECR, fronted by nginx with a"
        display " Let's Encrypt certificate.</p>"
        display "<p>Stack: <b>GnuCOBOL &rarr; socat &rarr; Docker &rarr;"
        display " ECR &rarr; EC2 &rarr; nginx &rarr; TLS</b></p>"
        display "<p>Health endpoint: <a href='/api/health'"
        display " style='color:#33ff33'>/api/health</a></p>"
        display "<p><i>IDENTIFICATION DIVISION. PROGRAM-ID. REGRET-NOTHING.</i></p>"
        display "</body></html>"
    end-if

    stop run.
