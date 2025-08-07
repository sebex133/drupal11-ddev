# Simple default VCL.
#ddev-generated
# For a more advanced example see https://github.com/mattiasgeniar/varnish-6.0-configuration-templates

vcl 4.1;
import std;

backend default {
  .host = "web";
  .port = "80";
}

# Add hostnames, IP addresses and subnets that are allowed to purge content
acl purge {
  "web";
  "drupal11.ddev.site";
  "localhost";
  "127.0.0.1";
  "0.0.0.0";
  "::1";
}

sub vcl_recv {
  if (std.port(server.ip) == 8025) {
    return (synth(750));
  }

  # Purge logic to remove objects from the cache
  if(req.method == "PURGE") {
    if(!client.ip ~ purge) {
      return(synth(405,"PURGE not allowed for this IP address " + client.ip));
    }
    return (purge);
  }

  # Ban logic to remove multiple objects from the cache at once. Tailored to Drupal's cache invalidation mechanism
  if(req.method == "BAN") {
    if(!client.ip ~ purge) {
      return(synth(405, "BAN not allowed for this IP address"));
    }

    if (req.http.Purge-Cache-Tags) {
      ban("obj.http.Purge-Cache-Tags ~ " + req.http.Purge-Cache-Tags);
    }
    else {
      ban("obj.http.x-url ~ " + req.url + " && obj.http.x-host == " + req.http.host);
    }

    return (synth(200, "Ban added."));
  }
}

sub vcl_synth {
  if (resp.status == 750) {
    set resp.status = 301;
    set resp.http.location = req.http.X-Forwarded-Proto + "://novarnish." + req.http.Host + req.url;
    set resp.reason = "Moved";
    return (deliver);
  }
}
