Find all my todos since the last extraction.
I give you permission to read every Teams chat that the discovery returns.
Answer tersely and in German.

## Steps

1. Run `todo otto-mate help` and follow that guide.
2. Run `todo otto-mate since`. This is the start of the window. The end is now.
3. Run `otto-mate auth` when a read fails with an AuthError.
4. Read these sources for the window:
   - Calendar and mail: `otto-mate read workflows activity`.
   - Planner: `otto-mate read planner my-tasks`.
   - To Do: every list from `otto-mate read todo lists`.
   - Teams chats: discover with `otto-mate read workflows chats --limit 500 --max-pages 20`.
     Then read every returned chat ID with `otto-mate read workflows chat-messages --limit 100`, 20 chat IDs per call.
   - Teams channels: search for my name with `otto-mate read teams search`. Read the channels that the hits name.
5. The harness saves large output in a file. Read that file with the read and grep tools. Do not use redirects or pipes.
6. Start the answer with the coverage: failed, partial, truncated, and unread sources.
7. Check each candidate for completion evidence: later messages in the same thread, my own replies, and notification mails.
8. List the candidates with a stable number, a category, a status, the evidence date, and the source.
   Categories: my own commitment, direct request to me, shared request, suggested follow-up.
   Keep the numbers stable for the whole session.
9. Never repeat passwords or tokens from messages.
10. Ask me which candidates to add.
    Add only those with `todo otto-mate add`.
    Write the item text in the language of the source and put the link to the source message into `url:`.
11. Ask me before `todo otto-mate finish`. Name the coverage gaps in that question.
