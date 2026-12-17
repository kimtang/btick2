
d)lib %btick2%/blib/berror/berror.q
 Plant behaviour-error collector umbrella plugin (see berror.server and berror.client).
 q) .import.require `berror.server
 q) .import.require `berror.client

.berror.summary:{ `sendTime`seq!($[`sendTime in key `.berror;.berror.sendTime;0nv];$[`seq in key `.berror;.berror.seq;0nj]) }

d).berror.summary
 Return current berror polling interval and last processed .bt.history sequence number
 q) .berror.summary[]
