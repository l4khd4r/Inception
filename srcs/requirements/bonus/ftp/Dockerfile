FROM debian:bookworm



RUN apt-get update && apt-get install -y --no-install-recommends \
    vsftpd \
    passwd \
    libpam0g \
 && rm -rf /var/lib/apt/lists/*





COPY ./conf/vsftpd.conf /etc/vsftpd.conf



COPY ./tools/entrypoint.sh /entrypoint.sh


EXPOSE 21 30000-30009

RUN chmod +x /entrypoint.sh


CMD ["/entrypoint.sh"]